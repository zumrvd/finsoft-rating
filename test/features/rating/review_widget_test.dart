import 'dart:convert';
import 'dart:io';

import 'package:finsoft_rating/app/app.dart';
import 'package:finsoft_rating/app/providers.dart';
import 'package:finsoft_rating/app/startup.dart';
import 'package:finsoft_rating/application/ports/actor.dart';
import 'package:finsoft_rating/application/ports/app_failure.dart';
import 'package:finsoft_rating/application/ports/result_exporter.dart';
import 'package:finsoft_rating/application/ports/backup_service.dart';
import 'package:finsoft_rating/application/ports/audit_recorder.dart';
import 'package:finsoft_rating/application/ports/file_store.dart';
import 'package:finsoft_rating/application/ports/parser_profile.dart';
import 'package:finsoft_rating/application/ports/run_repository.dart';
import 'package:finsoft_rating/application/ports/sales_source.dart';
import 'package:finsoft_rating/application/ports/share_actions.dart';
import 'package:finsoft_rating/application/review/review_session.dart';
import 'package:finsoft_rating/application/use_cases/import_day.dart';
import 'package:finsoft_rating/features/history/history_page.dart';
import 'package:finsoft_rating/features/rating/rating_controller.dart';
import 'package:finsoft_rating/features/rating/rating_state.dart';
import 'package:finsoft_rating/features/rating/widgets/control_summary.dart';
import 'package:finsoft_rating/features/rating/widgets/correction_banner.dart';
import 'package:finsoft_rating/features/rating/widgets/result_view.dart';
import 'package:finsoft_rating/features/rating/widgets/review_comparison_view.dart';
import 'package:finsoft_rating/l10n/app_localizations.dart';
import 'package:finsoft_rating/theme/tokens.dart';
import 'package:finsoft_rating/widgets/app_button.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';

final AppLocalizations l10n = lookupAppLocalizations(appLocale);

/// The guide's mock day (DESIGN.md Step 4) in roster spelling, plus an
/// optional unmatched name or unknown status. Fictional data only.
final class _GuideSource implements SalesSource {
  _GuideSource({this.extraName, this.extraStatus, this.hidden = false});

  final String? extraName;
  final String? extraStatus;
  final bool hidden;

  @override
  Future<Result<SalesReading, AppFailure>> readDay({
    required String sourcePath,
    required ParserProfile profile,
    LocalDate? selectedDate,
    required String tempRootDir,
  }) async {
    RawSaleRow row(int i, String date, String name, int minor, String st) =>
        RawSaleRow(
          rowIndex: i + 2,
          location: CellLocation(sheet: 'Sheet1', row: i + 2, column: 'B'),
          kind: RowKind.data,
          date: LocalDate.tryParse(date),
          rawDateText: date,
          employeeName: name,
          status: st,
          amount: Money.fromMinorUnits(minor),
        );
    final rows = [
      row(0, '2026-12-02', 'nigar. aliyeva', 182050, 'approved'),
      row(1, '2026-12-02', 'nigar. aliyeva', 160000, 'approved'),
      row(2, '2026-12-02', 'elchin. huseynov', 210000, 'approved'),
      row(3, '2026-12-02', 'gunel. gasimova', 210000, 'approved'),
      row(4, '2026-12-02', 'ilkin. rzayev', 95000, 'approved'),
      row(5, '2026-12-01', 'tural. guliyev', 50000, 'approved'),
      row(6, '2026-12-02', 'aysel. mammadova', 30000, 'approved'),
      if (extraName != null)
        row(7, '2026-12-02', extraName!, 12500, 'approved'),
      if (extraStatus != null)
        row(7, '2026-12-02', 'ilkin. rzayev', 12500, extraStatus!),
    ];
    final sha = 'c' * 64;
    return Ok(
      SalesReading(
        day: DayInput(
          selectedDate: selectedDate ?? LocalDate(2026, 12, 2),
          rows: rows,
          structuralFlags: StructuralFlags(
            hiddenColumns: hidden ? const ['E', 'F', 'G'] : const [],
          ),
          sourceSha256: sha,
        ),
        stagedPath: '$tempRootDir/staged.xlsx',
        sha256: sha,
        byteSize: 1000,
        sheetName: 'Sheet1',
        headerRow: 1,
        columnLetters: const {
          SalesColumn.date: 'A',
          SalesColumn.employeeName: 'B',
          SalesColumn.status: 'C',
          SalesColumn.amount: 'D',
        },
      ),
    );
  }
}

/// Result files kept in memory (path → SHA-256): widget tests run in a
/// fake-async zone where real file writes never finish. Real writing,
/// read-back, archiving and backups are tested in
/// `confirm_and_export_failure_injection_test.dart`.
final class _Disk {
  final Map<String, String> files = {};
  final List<String> archived = [];

  /// Archived copies (path → SHA-256), for "Bütövlüyü yoxla".
  final Map<String, String> archiveHashes = {};
  int writes = 0;

  /// How many of the next exports / archive copies fail.
  int failExports = 0;
  int failArchives = 0;

  /// Amounts the user typed in Excel (by employee ID), or a refusal.
  final Map<String, Money> excelEdits = {};
  AppFailure? excelRefusal;

  /// Simulates saving [path] in Excel: a new hash and [edits].
  void editInExcel(Map<String, Money> edits) {
    final path = files.keys.single;
    files[path] = 'f' * 64;
    excelEdits.addAll(edits);
  }
}

/// Records the share actions instead of starting programs.
final class _Share implements ShareActions {
  _Share({this.fail = false});

  final bool fail;
  final List<String> calls = [];

  Future<Result<void, ShareFailure>> _done(String call) async {
    calls.add(call);
    return fail
        ? const Err(ShareFailure(code: ShareFailureCode.actionFailed))
        : const Ok(null);
  }

  @override
  Future<Result<void, ShareFailure>> openReadOnly(String path) =>
      _done('readOnly:$path');

  @override
  Future<Result<void, ShareFailure>> openForEdit(String path) =>
      _done('edit:$path');

  @override
  Future<Result<void, ShareFailure>> revealInFolder(String path) =>
      _done('reveal:$path');

  @override
  Future<Result<void, ShareFailure>> copyFileToClipboard(String path) =>
      _done('copy:$path');

  @override
  Future<Result<void, ShareFailure>> openEmailDraft({
    required String subject,
    required String body,
  }) => _done('email:$subject|$body');
}

final class _Exporter implements ResultExporter {
  _Exporter(this.disk);

  final _Disk disk;

  @override
  Future<Result<ExportResult, AppFailure>> export(ExportRequest r) async {
    if (disk.failExports > 0) {
      disk.failExports--;
      return const Err(ExportFailure(code: ExportFailureCode.writeFailed));
    }
    final date = r.ranking.runDate!.toIsoString();
    final base =
        r.baseName ??
        '${r.labels.fileNamePrefix}_$date${r.versionNo > 1 ? '_v${r.versionNo}' : ''}';
    var path = '${r.outputDir}/$base.xlsx';
    for (var k = 2; disk.files.containsKey(path); k++) {
      path = '${r.outputDir}/${base}_$k.xlsx';
    }
    final sha = (disk.writes++).toRadixString(16).padLeft(64, 'd');
    disk.files[path] = sha;
    return Ok(
      ExportResult(
        path: path,
        fileName: path.split('/').last,
        sha256: sha,
        byteSize: 1,
      ),
    );
  }

  @override
  Future<Result<void, AppFailure>> verifyFile(
    ExportRequest request,
    String path,
  ) async => disk.files.containsKey(path)
      ? const Ok(null)
      : const Err(ExportFailure(code: ExportFailureCode.fileMismatch));

  @override
  Future<Result<Map<String, Money>, AppFailure>> readShownTotals(
    ExportRequest request,
    String path,
  ) async {
    if (disk.excelRefusal case final refusal?) return Err(refusal);
    return Ok({
      for (final r in request.ranking.rankedRows)
        r.employeeId: disk.excelEdits[r.employeeId] ?? r.total,
    });
  }
}

final class _Files implements FileStore {
  _Files(this.disk);

  final _Disk disk;

  bool _staged(String path) => path.endsWith('staged.xlsx');

  @override
  Future<Result<String, AppFailure>> sha256OfFile(String path) async {
    if (_staged(path)) return Ok('c' * 64);
    final sha = disk.files[path] ?? disk.archiveHashes[path];
    return sha == null
        ? const Err(FileStoreFailure(code: FileStoreFailureCode.sourceMissing))
        : Ok(sha);
  }

  @override
  Future<void> deleteTempFile(String tempPath) async =>
      disk.files.remove(tempPath);

  @override
  Future<Result<String, AppFailure>> renameNoOverwrite(
    String path,
    String newBaseName,
  ) async {
    final sha = disk.files.remove(path)!;
    final dir = path.substring(0, path.lastIndexOf('/'));
    var target = '$dir/$newBaseName.xlsx';
    for (var k = 2; disk.files.containsKey(target); k++) {
      target = '$dir/${newBaseName}_$k.xlsx';
    }
    disk.files[target] = sha;
    return Ok(target);
  }

  @override
  Future<Result<StagedFile, AppFailure>> archiveFileImmutable(
    String sourcePath,
    String archiveDir,
    String targetFileName,
  ) async {
    if (disk.failArchives > 0) {
      disk.failArchives--;
      return const Err(FileStoreFailure(code: FileStoreFailureCode.copyFailed));
    }
    final target = '$archiveDir/$targetFileName';
    disk.archived.add(target);
    final sha = _staged(sourcePath) ? 'c' * 64 : disk.files[sourcePath]!;
    disk.archiveHashes[target] = sha;
    return Ok(StagedFile(tempPath: target, sha256: sha, byteSize: 1));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

final class _Backup implements BackupService {
  _Backup({this.fail = false});

  final bool fail;

  @override
  Future<Result<BackupResult, AppFailure>> createBackup({
    required String backupDir,
    String? secondaryBackupDir,
    required String reasonCode,
    required Actor actor,
  }) async => fail
      ? const Err(BackupFailure(code: BackupFailureCode.backupFailed))
      : Ok(
          BackupResult(
            backupPath: '$backupDir/b.db',
            sha256: 'e' * 64,
            sizeBytes: 1,
            prunedFileNames: const [],
          ),
        );

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

/// An audit log that refuses every write (disk full, locked database).
final class _BrokenAudit implements AuditRecorder {
  @override
  Future<Result<void, AuditFailure>> record({
    required Actor actor,
    required String actionCode,
    required String entityType,
    required String entityId,
    Map<String, Object?> metadata = const {},
  }) async => const Err(AuditFailure(code: AuditFailureCode.writeFailed));
}

Future<StartedApp> _pump(
  WidgetTester tester, {
  String? extraName,
  String? extraStatus,
  bool hidden = false,
  bool brokenAudit = false,
  bool brokenBackup = false,
  _Disk? disk,
  _Share? share,
}) async {
  final files = disk ?? _Disk();
  final started = await tester.runAsync(() async {
    final dir = Directory.systemTemp.createTempSync('finsoft_review_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final result = await AppStartup(
      dataDir: dir.path,
      seedMockRoster: true,
    ).run();
    return (result as Ok<StartedApp, StartupFailure>).value;
  });
  addTearDown(() => tester.runAsync(started!.db.close));
  await tester.binding.setSurfaceSize(const Size(1440, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        startupProvider.overrideWith((ref) async => Ok(started!)),
        salesSourceProvider.overrideWithValue(
          _GuideSource(
            extraName: extraName,
            extraStatus: extraStatus,
            hidden: hidden,
          ),
        ),
        fileStoreProvider.overrideWithValue(_Files(files)),
        resultExporterProvider.overrideWithValue(_Exporter(files)),
        backupServiceProvider.overrideWithValue(_Backup(fail: brokenBackup)),
        shareActionsProvider.overrideWithValue(share ?? _Share()),
        pickXlsxFileProvider.overrideWithValue(
          () async => '/mock/FinSoft_ixrac.xlsx',
        ),
        loadingStepPacingProvider.overrideWithValue(Duration.zero),
        if (brokenAudit)
          auditRecorderProvider.overrideWithValue(_BrokenAudit()),
      ],
      child: const FinSoftRatingApp(),
    ),
  );
  await tester.pumpAndSettle();
  await _tap(tester, l10n.ratingPickFile);
  await _tap(tester, '2026-12-02');
  await _tap(tester, l10n.previewContinue);
  return started!;
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

Future<void> _ctrl(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pumpAndSettle();
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

ReviewSession _session(WidgetTester tester) =>
    (_container(tester).read(ratingControllerProvider) as RatingChecked)
        .review!;

int _row(WidgetTester tester, String name) =>
    _session(tester).model.right.indexWhere((r) => r.displayName == name);

double _offset(WidgetTester tester, Key list) => tester
    .state<ScrollableState>(
      find.descendant(of: find.byKey(list), matching: find.byType(Scrollable)),
    )
    .position
    .pixels;

String _money(WidgetTester tester, int minor) => _container(
  tester,
).read(moneyFormatterProvider).format(Money.fromMinorUnits(minor));

/// Opens the review and edits gunel. gasimova to 2,010.00 with F2.
Future<void> _openWithRed(WidgetTester tester) async {
  await _tap(tester, l10n.reviewTitle);
  final g = _row(tester, 'gunel. gasimova');
  await tester.tap(find.byKey(ValueKey('review-right-$g')));
  await tester.pumpAndSettle();
  await _key(tester, LogicalKeyboardKey.f2);
  await tester.enterText(find.byKey(ReviewComparisonView.editFieldKey), '2010');
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
}

Future<List<(String, Map<String, Object?>)>> _audit(
  WidgetTester tester,
  StartedApp app,
) async {
  final rows = await tester.runAsync(
    () => app.db.select(app.db.auditLog).get(),
  );
  return [
    for (final r in rows!)
      if (r.actionCode.startsWith('review_'))
        (r.actionCode, jsonDecode(r.metadataJson) as Map<String, Object?>),
  ];
}

void main() {
  testWidgets('the review opens on the first difference with both panes, '
      'the tags and the totals', (tester) async {
    await _pump(tester, hidden: true);
    // Three hidden columns need a confirmation first (a yes, no reason).
    await _tap(tester, l10n.reviewTitle);
    expect(find.text(l10n.issueHiddenStructure), findsOneWidget);
    await _tap(tester, l10n.issueActionConfirm);
    await tester.tap(find.byKey(const ValueKey('sure-yes')));
    await tester.pumpAndSettle();

    expect(find.text(l10n.headerTitle(l10n.reviewTitle)), findsOneWidget);
    expect(find.text(l10n.reviewHeading('2026-12-02')), findsOneWidget);
    expect(find.text(l10n.reviewProgress(0, 7)), findsOneWidget);
    expect(find.text(l10n.reviewApproveAll(7)), findsOneWidget);
    expect(find.text(l10n.reviewTagOriginal), findsOneWidget);
    expect(find.text(l10n.previewHidden(3)), findsOneWidget);
    expect(find.text(l10n.reviewTagFinal), findsOneWidget);
    expect(find.text(l10n.reviewFooterExpected), findsOneWidget);
    expect(find.text(_money(tester, 887050)), findsNWidgets(2));
    final toolbar = tester.widget<Text>(
      find.byKey(const ValueKey('review-toolbar-text')),
    );
    expect(
      toolbar.textSpan!.toPlainText(),
      '${l10n.reviewDiff}${l10n.reviewPosition(1, 7)} · ${l10n.reasonOtherDate}',
    );
    expect(find.byKey(ReviewComparisonView.arrowKey), findsOneWidget);
    expect(find.text(l10n.reviewStatusWarn(7)), findsOneWidget);
    final finish = tester.widget<AppButton>(
      find.byKey(const ValueKey('review-finish')),
    );
    expect(finish.onPressed, isNull, reason: 'locked while rows are open');
    expect(finish.icon, AppIcons.lock);
  });

  testWidgets('a red row is centred on the guide with left row 3 and right '
      'row 2 on one line, and a two-sided red arrow', (tester) async {
    await _pump(tester);
    await _openWithRed(tester);

    expect(find.text(l10n.reviewToastEdited), findsOneWidget);
    final s = _session(tester);
    final g = _row(tester, 'gunel. gasimova');
    expect(s.current, g);
    expect(s.kind(g), ReviewKind.red);
    expect(s.queue.first, g);
    // Right index 2, left index 3: centres at index × 27 + 13.5.
    expect(_offset(tester, ReviewComparisonView.rightListKey), 2 * 27 + 13.5);
    expect(_offset(tester, ReviewComparisonView.leftListKey), 3 * 27 + 13.5);
    final arrow = tester.widget<CustomPaint>(
      find.byKey(ReviewComparisonView.arrowKey),
    );
    final painter = arrow.painter! as ReviewArrowPainter;
    expect(painter.color, AppColors.errText);
    expect(painter.noLeft, isFalse);
    expect(find.text(l10n.reasonRed), findsWidgets);
    final shown = tester.widget<Text>(
      find.byKey(const ValueKey('review-shown-total')),
    );
    expect(shown.data, _money(tester, 878050));
    expect(shown.style!.color, AppColors.errText);
    expect(find.text(l10n.reviewStatusRed(1)), findsOneWidget);
    expect(find.text(l10n.reviewAllow), findsOneWidget);
  });

  testWidgets('Enter on the red row opens dialog A with "Ləğv et" focused; '
      'Esc allows nothing; the danger button allows it', (tester) async {
    final app = await _pump(tester);
    await _openWithRed(tester);
    final g = _row(tester, 'gunel. gasimova');

    await _key(tester, LogicalKeyboardKey.enter);
    expect(find.text(l10n.dialogAllowTitle), findsOneWidget);
    expect(
      find.text(
        l10n.dialogAllowBody(
          'gunel. gasimova',
          _money(tester, 210000),
          _money(tester, 201000),
          _money(tester, 9000),
        ),
      ),
      findsOneWidget,
    );
    final focused = FocusManager.instance.primaryFocus!.context!;
    expect(
      find.ancestor(
        of: find.byElementPredicate((e) => e == focused),
        matching: find.byKey(const ValueKey('allow-cancel')),
      ),
      findsOneWidget,
      reason: '"Ləğv et" holds the focus',
    );
    await _key(tester, LogicalKeyboardKey.escape);
    expect(find.text(l10n.dialogAllowTitle), findsNothing);
    expect(_session(tester).kind(g), ReviewKind.red);

    await _key(tester, LogicalKeyboardKey.enter);
    await tester.tap(find.byKey(const ValueKey('allow-yes')));
    await tester.pumpAndSettle();
    expect(_session(tester).kind(g), ReviewKind.allowedRed);
    expect(find.text(l10n.reviewToastAllowed), findsOneWidget);
    expect(find.text(l10n.reviewAllowedRowPill), findsOneWidget);
    expect(find.text(l10n.reviewAllowedPill(1)), findsOneWidget);
    expect(_session(tester).current, _row(tester, 'tural. guliyev'));

    final audit = await _audit(tester, app);
    final allowed = audit.singleWhere((e) => e.$1 == 'review_red_row_allowed');
    expect(allowed.$2['expected_minor'], 210000);
    expect(allowed.$2['shown_minor'], 201000);
    expect(audit.map((e) => e.$1), contains('review_total_edited'));
    final edited = audit.firstWhere((e) => e.$1 == 'review_total_edited');
    expect(edited.$2.containsKey('shown_minor'), isFalse, reason: 'no amount');
  });

  testWidgets('editing the total back to 2,100.00 makes the row ok and the '
      'footer 8,870.50 again', (tester) async {
    await _pump(tester);
    await _openWithRed(tester);
    final g = _row(tester, 'gunel. gasimova');
    final cell = find.byKey(ValueKey('review-total-$g'));
    await tester.tap(cell);
    await tester.pump(kDoubleTapMinTime);
    await tester.tap(cell);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(ReviewComparisonView.editFieldKey),
      '2100,00',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    final s = _session(tester);
    expect(s.kind(g), ReviewKind.ok);
    expect(s.queue, isNot(contains(g)));
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('review-shown-total')))
          .data,
      _money(tester, 887050),
    );
  });

  testWidgets('a bad typed value or Esc cancels the edit', (tester) async {
    await _pump(tester);
    await _tap(tester, l10n.reviewTitle);
    final before = _session(tester);
    await _key(tester, LogicalKeyboardKey.f2);
    await tester.enterText(
      find.byKey(ReviewComparisonView.editFieldKey),
      '1.234',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(identical(_session(tester), before), isFalse);
    expect(_session(tester).shownTotal, before.shownTotal);
    await _key(tester, LogicalKeyboardKey.f2);
    await tester.enterText(find.byKey(ReviewComparisonView.editFieldKey), '5');
    await _key(tester, LogicalKeyboardKey.escape);
    expect(find.byKey(ReviewComparisonView.editFieldKey), findsNothing);
    expect(_session(tester).shownTotal, before.shownTotal);
  });

  testWidgets('the queue after the red row is tural, then chinare, leyla, '
      'orkhan, ramin, shafa, ulvi; a right-only row shows the ∅ arrow and '
      'the left pane goes to the list end', (tester) async {
    await _pump(tester);
    await _openWithRed(tester);
    final s = _session(tester);
    expect(
      [for (final i in s.queue) s.model.right[i].displayName],
      [
        'gunel. gasimova',
        'tural. guliyev',
        'chinare. babayeva',
        'leyla. isgenderova',
        'orkhan. hasanov',
        'ramin. ahmadov',
        'shafa. nabiyeva',
        'ulvi. jafarov',
      ],
    );
    await _key(tester, LogicalKeyboardKey.arrowDown);
    await _key(tester, LogicalKeyboardKey.arrowDown);
    expect(_session(tester).current, _row(tester, 'chinare. babayeva'));
    final painter =
        tester
                .widget<CustomPaint>(find.byKey(ReviewComparisonView.arrowKey))
                .painter!
            as ReviewArrowPainter;
    expect(painter.noLeft, isTrue);
    expect(painter.color, AppColors.warnText);
    expect(
      find.text('${l10n.reasonNoSales}\n${l10n.reviewNotInOriginal}'),
      findsOneWidget,
    );
    final left = tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byKey(ReviewComparisonView.leftListKey),
            matching: find.byType(Scrollable),
          ),
        )
        .position;
    expect(left.pixels, left.maxScrollExtent, reason: 'list end');
  });

  testWidgets('holding Enter approves one row only', (tester) async {
    await _pump(tester);
    await _tap(tester, l10n.reviewTitle);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
    for (var i = 0; i < 4; i++) {
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter);
    }
    await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(_session(tester).approved, hasLength(1));
    expect(find.text(l10n.reviewProgress(1, 7)), findsOneWidget);
  });

  testWidgets('Ctrl+Enter on "Satış yoxdur" approves all six rows of that '
      'reason; Ctrl+Z undoes the whole group', (tester) async {
    final app = await _pump(tester);
    await _tap(tester, l10n.reviewTitle);
    await _key(tester, LogicalKeyboardKey.arrowDown);
    await _ctrl(tester, LogicalKeyboardKey.enter);
    final s = _session(tester);
    expect(s.approved, hasLength(6));
    expect(s.unresolved, [_row(tester, 'tural. guliyev')]);
    await _ctrl(tester, LogicalKeyboardKey.keyZ);
    expect(_session(tester).approved, isEmpty);
    final codes = (await _audit(tester, app)).map((e) => e.$1).toList();
    expect(codes, ['review_rows_approved', 'review_undone']);
    final group = (await _audit(tester, app)).first.$2;
    expect(group['mode'], 'group');
    expect(group['employee_ids'], hasLength(6));
  });

  testWidgets('"Hamısını təsdiqlə" never touches a red row; "Bitir" stays '
      'locked until the red row is allowed, then dialog B asks', (
    tester,
  ) async {
    final disk = _Disk();
    final app = await _pump(tester, disk: disk);
    await _openWithRed(tester);
    await tester.tap(find.text(l10n.reviewApproveAll(7)));
    await tester.pumpAndSettle();
    final g = _row(tester, 'gunel. gasimova');
    expect(_session(tester).kind(g), ReviewKind.red);
    expect(_session(tester).unresolvedWarnCount, 0);
    expect(
      tester
          .widget<AppButton>(find.byKey(const ValueKey('review-finish')))
          .onPressed,
      isNull,
    );

    _container(tester).read(ratingControllerProvider.notifier).reviewSelect(g);
    await tester.pumpAndSettle();
    await _key(tester, LogicalKeyboardKey.enter);
    await tester.tap(find.byKey(const ValueKey('allow-yes')));
    await tester.pumpAndSettle();
    expect(find.text(l10n.reviewStatusAllowed(1)), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('review-finish')));
    await tester.pumpAndSettle();
    expect(find.text(l10n.dialogFinishTitle), findsOneWidget);
    expect(
      find.textContaining(
        l10n.dialogFinishLine(
          'gunel. gasimova',
          _money(tester, 210000),
          _money(tester, 201000),
        ),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('finish-back')));
    await tester.pumpAndSettle();
    expect(_session(tester).finished, isFalse);

    await tester.tap(find.byKey(const ValueKey('review-finish')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('finish-continue')));
    await tester.pumpAndSettle();

    // Back on the result: the file is approved (S25), the allowed pill
    // stays. The edited amount made the app write the file again first.
    expect(find.text(l10n.toastFileApproved), findsOneWidget);
    expect(find.text(l10n.resultViewReview), findsOneWidget);
    expect(find.byKey(ResultView.allowedPillKey), findsOneWidget);
    expect(find.text(l10n.resultAllowedPill(1)), findsOneWidget);
    expect(find.text(l10n.statusApproved), findsOneWidget);
    expect(disk.writes, 2, reason: 'draft, then the file with the edit');
    expect(disk.files.keys.single, endsWith('/Reytinq_2026-12-02.xlsx'));
    final runs = await tester.runAsync(() => app.db.select(app.db.runs).get());
    expect(runs!.single.status, 'final');
    expect(runs.single.outputSha256, disk.files.values.single);
    // S26: an approved file can be shared.
    expect(find.text(l10n.resultShareLocked), findsNothing);
    expect(
      tester.widget<AppButton>(find.byKey(ResultView.shareKey)).onPressed,
      isNotNull,
    );
  });

  testWidgets('"İcazəni ləğv et" takes back an allowance', (tester) async {
    await _pump(tester);
    await _openWithRed(tester);
    await _key(tester, LogicalKeyboardKey.enter);
    await tester.tap(find.byKey(const ValueKey('allow-yes')));
    await tester.pumpAndSettle();
    await _key(tester, LogicalKeyboardKey.arrowUp);
    expect(find.byKey(const ValueKey('review-revoke')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('review-revoke')));
    await tester.pumpAndSettle();
    expect(
      _session(tester).kind(_row(tester, 'gunel. gasimova')),
      ReviewKind.red,
    );
    expect(find.text(l10n.reviewAllowedRowPill), findsNothing);
  });

  testWidgets('an unmatched name blocks: the review lists it first and the '
      'row is excluded after a yes, then the comparison opens', (tester) async {
    await _pump(tester, extraName: 'Aysel M.');
    expect(
      find.descendant(
        of: find.byKey(ResultView.blockingPillKey),
        matching: find.text(l10n.resultBlockingCount(1)),
      ),
      findsOneWidget,
    );
    await _tap(tester, l10n.reviewTitle);
    expect(find.text(l10n.issueUnresolvedEmployee), findsOneWidget);
    expect(find.text(l10n.issuesBlockingHeading(1)), findsOneWidget);
    expect(
      find.text(l10n.issueLocationColumn('Sheet1', 9, 'B')),
      findsOneWidget,
    );
    expect(find.text(l10n.issueDetailName('Aysel M.')), findsOneWidget);
    expect(
      find.text(l10n.issueActionConfirm),
      findsNothing,
      reason: 'blocking',
    );

    await _tap(tester, l10n.issueActionExclude);
    expect(find.text(l10n.sureExcludeBody(9)), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sure-yes')));
    await tester.pumpAndSettle();
    expect(find.text(l10n.issueUnresolvedEmployee), findsNothing);
    expect(find.text(l10n.reviewTagFinal), findsOneWidget);
  });

  testWidgets('an unknown status is added to the excluded list after a yes; '
      'a new profile version is saved', (tester) async {
    final app = await _pump(tester, extraStatus: 'pending');
    await _tap(tester, l10n.reviewTitle);
    expect(find.text(l10n.issueUnknownStatus), findsOneWidget);
    expect(find.text(l10n.issueDetailStatus('pending', 1)), findsOneWidget);
    await _tap(tester, l10n.issueActionAddExcluded);
    expect(find.text(l10n.sureAddExcludedBody('pending', 1)), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sure-yes')));
    await tester.pumpAndSettle();
    expect(find.text(l10n.issueUnknownStatus), findsNothing);
    expect(find.text(l10n.reviewTagFinal), findsOneWidget);
    final profiles = await tester.runAsync(
      () => app.db.select(app.db.parserProfiles).get(),
    );
    expect(profiles, hasLength(2));
  });

  testWidgets('a failed audit write changes nothing and says why', (
    tester,
  ) async {
    await _pump(tester, brokenAudit: true);
    await _tap(tester, l10n.reviewTitle);
    final before = _session(tester);
    await _key(tester, LogicalKeyboardKey.enter);
    expect(identical(_session(tester), before), isTrue);
    expect(_session(tester).approved, isEmpty);
    expect(find.text(l10n.failureAuditWrite), findsOneWidget);
  });

  testWidgets('"Bitir" shows the control summary first: rows, money, file '
      'total, dual computation, rules and the source hash; "Geri qayıt" '
      'keeps the review open, "Təsdiqlə" finishes it', (tester) async {
    await _pump(tester);
    await _tap(tester, l10n.reviewTitle);
    await tester.tap(find.text(l10n.reviewApproveAll(7)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('review-finish')));
    await tester.pumpAndSettle();

    expect(find.text(l10n.summaryTitle), findsOneWidget);
    expect(find.text(l10n.summaryIntro), findsOneWidget);
    final summary = find.byKey(ControlSummary.summaryKey);
    Finder line(String text) =>
        find.descendant(of: summary, matching: find.text(text));
    for (final text in [
      l10n.summaryDate('2026-12-02', 1),
      l10n.summaryRowsRead(7),
      l10n.summaryApproved(6),
      l10n.summaryExcludedStatus(0),
      l10n.summaryExcludedDate(1),
      l10n.summaryBlank(0),
      l10n.summaryUserExcluded(0),
      l10n.summaryRejected(0),
      l10n.summaryRowsBalanced,
      l10n.summaryMoney(
        _money(tester, 887050),
        _money(tester, 887050),
        _money(tester, 0),
      ),
      l10n.summaryFileTotalAbsent,
      l10n.summaryDualPath,
      l10n.summaryInvariants,
      l10n.summarySource('c' * 12),
    ]) {
      expect(line(text), findsOneWidget, reason: text);
    }
    expect(
      find.text(l10n.summaryShownTotal(_money(tester, 887050))),
      findsNothing,
    );
    expect(find.text(l10n.dialogFinishTitle), findsNothing);

    await tester.tap(find.byKey(const ValueKey('finish-back')));
    await tester.pumpAndSettle();
    expect(_session(tester).finished, isFalse);
    expect(find.byKey(ControlSummary.summaryKey), findsNothing);

    await tester.tap(find.byKey(const ValueKey('review-finish')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('finish-continue')),
        matching: find.text(l10n.summaryConfirm),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('finish-continue')));
    await tester.pumpAndSettle();
    expect(find.text(l10n.toastFileApproved), findsOneWidget);
    expect(find.text(l10n.resultViewReview), findsOneWidget);
  });

  testWidgets('with an allowed red row the summary sits under dialog B and '
      'names the edited total of the final file', (tester) async {
    await _pump(tester);
    await _openWithRed(tester);
    await _key(tester, LogicalKeyboardKey.enter);
    await tester.tap(find.byKey(const ValueKey('allow-yes')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.reviewApproveAll(7)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('review-finish')));
    await tester.pumpAndSettle();
    expect(find.text(l10n.dialogFinishTitle), findsOneWidget);
    expect(find.byKey(ControlSummary.summaryKey), findsOneWidget);
    expect(
      find.text(l10n.summaryShownTotal(_money(tester, 878050))),
      findsOneWidget,
    );
    expect(find.text(l10n.dialogFinishContinue), findsOneWidget);
  });

  testWidgets('a date with a final run asks for a corrected version at once: '
      '"İmtina et" leaves the file, "Düzəliş edilmiş versiya yarat (v2)" '
      'saves a v2 draft that supersedes the final run', (tester) async {
    final app = await _pump(tester);
    final container = _container(tester);
    final first =
        (container.read(ratingControllerProvider) as RatingChecked).checked;
    expect(first.needsCorrection, isFalse);
    expect(find.text(l10n.correctionTitle), findsNothing);
    final finalized = await tester.runAsync(
      () => container
          .read(runRepositoryProvider)
          .finalizeRun(
            draftRunId: first.draft!.id,
            ranking: first.ranking,
            sourceSha256: first.context.reading.sha256,
            versionNo: 1,
            outputSha256: 'a' * 64,
            outputPath: '${app.dataDir}/Reytinq_2026-12-02.xlsx',
            archiveSourcePath: '${app.dataDir}/archive/source.xlsx',
            archiveOutputPath: '${app.dataDir}/archive/result.xlsx',
            actor: container.read(actorProvider),
          ),
    );
    final finalRun = (finalized! as Ok<StoredRun, AppFailure>).value;

    Future<void> again() async {
      await tester.tap(find.text(l10n.ratingNewFile));
      await tester.pumpAndSettle();
      await _tap(tester, l10n.ratingPickFile);
      await _tap(tester, '2026-12-02');
      await _tap(tester, l10n.previewContinue);
    }

    await again();
    expect(find.text(l10n.correctionTitle), findsOneWidget);
    expect(find.text(l10n.correctionBody('2026-12-02', 1, 2)), findsOneWidget);
    final focused = FocusManager.instance.primaryFocus!.context!;
    expect(
      find.ancestor(
        of: find.byElementPredicate((e) => e == focused),
        matching: find.byKey(const ValueKey('correction-cancel')),
      ),
      findsOneWidget,
      reason: '"İmtina et" holds the focus',
    );
    await tester.tap(find.byKey(const ValueKey('correction-cancel')));
    await tester.pumpAndSettle();
    expect(container.read(ratingControllerProvider), isA<RatingIdle>());

    await _tap(tester, l10n.ratingPickFile);
    await _tap(tester, '2026-12-02');
    await _tap(tester, l10n.previewContinue);
    final waiting =
        (container.read(ratingControllerProvider) as RatingChecked).checked;
    expect(waiting.needsCorrection, isTrue);
    expect(waiting.draft, isNull, reason: 'nothing saved before the yes');
    await tester.tap(find.byKey(const ValueKey('correction-yes')));
    await tester.pumpAndSettle();

    final v2 =
        (container.read(ratingControllerProvider) as RatingChecked).checked;
    expect(v2.correctionConfirmed, isTrue);
    expect(v2.draft!.versionNo, 2);
    expect(v2.draft!.supersedesRunId, finalRun.id);
    expect(v2.draft!.correctionReason, userConfirmedReason);
    expect(find.text(l10n.correctionToast), findsOneWidget);
    expect(find.byKey(ResultView.correctionPillKey), findsOneWidget);
    expect(find.text(l10n.resultCorrectionPill(2)), findsOneWidget);
    expect(find.byKey(ResultView.existingFinalKey), findsNothing);
    await _tap(tester, l10n.reviewTitle);
    expect(find.text(l10n.reviewTagFinal), findsOneWidget);
  });

  testWidgets('Esc on the corrected-version question also leaves the file', (
    tester,
  ) async {
    final app = await _pump(tester);
    final container = _container(tester);
    final first =
        (container.read(ratingControllerProvider) as RatingChecked).checked;
    await tester.runAsync(
      () => container
          .read(runRepositoryProvider)
          .finalizeRun(
            draftRunId: first.draft!.id,
            ranking: first.ranking,
            sourceSha256: first.context.reading.sha256,
            versionNo: 1,
            outputSha256: 'a' * 64,
            outputPath: '${app.dataDir}/Reytinq_2026-12-02.xlsx',
            archiveSourcePath: '${app.dataDir}/archive/source.xlsx',
            archiveOutputPath: '${app.dataDir}/archive/result.xlsx',
            actor: container.read(actorProvider),
          ),
    );
    await tester.tap(find.text(l10n.ratingNewFile));
    await tester.pumpAndSettle();
    await _tap(tester, l10n.ratingPickFile);
    await _tap(tester, '2026-12-02');
    await _tap(tester, l10n.previewContinue);
    expect(find.text(l10n.correctionTitle), findsOneWidget);
    await _key(tester, LogicalKeyboardKey.escape);
    expect(container.read(ratingControllerProvider), isA<RatingIdle>());
  });

  testWidgets('a failed approval keeps the run a draft and the review open, '
      'shows why in the bottom bar, and pressing again finishes with one '
      'set of archive copies', (tester) async {
    final disk = _Disk()..failArchives = 1;
    final app = await _pump(tester, disk: disk);
    await _tap(tester, l10n.reviewTitle);
    await tester.tap(find.text(l10n.reviewApproveAll(7)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('review-finish')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('finish-continue')));
    await tester.pumpAndSettle();

    expect(find.text(l10n.failureFileStagingFailed), findsWidgets);
    expect(_session(tester).finished, isFalse);
    expect(find.byKey(ReviewComparisonView.editFieldKey), findsNothing);
    var runs = await tester.runAsync(() => app.db.select(app.db.runs).get());
    expect(runs!.single.status, 'draft');

    await tester.tap(find.byKey(const ValueKey('review-finish')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('finish-continue')));
    await tester.pumpAndSettle();
    expect(find.text(l10n.toastFileApproved), findsOneWidget);
    expect(disk.archived, hasLength(2), reason: 'source and result once');
    expect(disk.files, hasLength(1));
    runs = await tester.runAsync(() => app.db.select(app.db.runs).get());
    expect(runs!.single.status, 'final');
  });

  testWidgets('approval stores what Tarixçə shows: orange rows, fixed and '
      'allowed red rows, decisions and the shown total (S29)', (tester) async {
    final app = await _pump(tester);
    await _openWithRed(tester);
    await _key(tester, LogicalKeyboardKey.enter);
    await tester.tap(find.byKey(const ValueKey('allow-yes')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.reviewApproveAll(7)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('review-finish')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('finish-continue')));
    await tester.pumpAndSettle();
    expect(find.text(l10n.toastFileApproved), findsOneWidget);

    final run = (await tester.runAsync(
      () => app.db.select(app.db.runs).get(),
    ))!.single;
    expect(run.status, 'final');
    expect(run.warnCount, 7);
    expect(run.fixedRedCount, 0);
    expect(run.allowedRedCount, 1);
    expect(
      run.decisionCount,
      0,
      reason: 'this mock day needs no issue decision',
    );
    expect(run.shownTotalMinor, 878050);
    expect(run.grandTotalMinor, isNot(878050));
  });

  testWidgets('a red row edited back before approval is stored as fixed, '
      'with the computed total shown (S29)', (tester) async {
    final app = await _pump(tester);
    await _openWithRed(tester);
    await _key(tester, LogicalKeyboardKey.f2);
    await tester.enterText(
      find.byKey(ReviewComparisonView.editFieldKey),
      '2100',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.reviewApproveAll(7)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('review-finish')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('finish-continue')));
    await tester.pumpAndSettle();

    final run = (await tester.runAsync(
      () => app.db.select(app.db.runs).get(),
    ))!.single;
    expect(run.status, 'final');
    expect(run.fixedRedCount, 1);
    expect(run.allowedRedCount, 0);
    expect(run.shownTotalMinor, run.grandTotalMinor);
  });

  testWidgets('a double press approves once', (tester) async {
    final disk = _Disk();
    final app = await _pump(tester, disk: disk);
    await _tap(tester, l10n.reviewTitle);
    await tester.tap(find.text(l10n.reviewApproveAll(7)));
    await tester.pumpAndSettle();
    final ctrl = _container(tester).read(ratingControllerProvider.notifier);
    final first = ctrl.reviewFinish();
    final second = ctrl.reviewFinish();
    await tester.pumpAndSettle();
    await first;
    await second;
    await tester.pumpAndSettle();
    expect(disk.archived, hasLength(2));
    final audit = await tester.runAsync(
      () => app.db.select(app.db.auditLog).get(),
    );
    expect(audit!.where((e) => e.actionCode == 'run_finalized'), hasLength(1));
  });

  testWidgets('a failed backup after approval keeps the run final and '
      'warns on the result', (tester) async {
    final app = await _pump(tester, brokenBackup: true);
    await _tap(tester, l10n.reviewTitle);
    await tester.tap(find.text(l10n.reviewApproveAll(7)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('review-finish')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('finish-continue')));
    await tester.pumpAndSettle();
    expect(find.byKey(ResultView.backupWarningKey), findsOneWidget);
    expect(find.text(l10n.resultBackupWarning), findsOneWidget);
    expect(find.text(l10n.statusApproved), findsOneWidget);
    final runs = await tester.runAsync(() => app.db.select(app.db.runs).get());
    expect(runs!.single.status, 'final');
  });

  testWidgets('a failed draft write shows why with a retry button; Bitir '
      'stays locked until the file exists', (tester) async {
    final disk = _Disk()..failExports = 1;
    await _pump(tester, disk: disk);
    expect(find.byKey(ResultView.writeFailureKey), findsOneWidget);
    expect(disk.files, isEmpty);
    await _tap(tester, l10n.reviewTitle);
    await tester.tap(find.text(l10n.reviewApproveAll(7)));
    await tester.pumpAndSettle();
    final finish = tester.widget<AppButton>(
      find.byKey(const ValueKey('review-finish')),
    );
    expect(finish.onPressed, isNull);
    await _tap(tester, l10n.reviewBack);

    await _tap(tester, l10n.resultRetryWrite);
    expect(find.byKey(ResultView.writeFailureKey), findsNothing);
    expect(find.text(l10n.resultFileReady), findsOneWidget);
    expect(disk.files, hasLength(1));
  });

  testWidgets('renaming on the result renames the draft file itself', (
    tester,
  ) async {
    final disk = _Disk();
    final app = await _pump(tester, disk: disk);
    await tester.tap(find.byTooltip(l10n.resultRename));
    await tester.pump();
    await tester.enterText(
      find.byKey(const ValueKey('result-rename-field')),
      'Dekabr',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(disk.files.keys.single, endsWith('/Dekabr.xlsx'));
    expect(find.text(l10n.resultFileName('Dekabr')), findsOneWidget);
    final runs = await tester.runAsync(() => app.db.select(app.db.runs).get());
    expect(runs!.single.outputPath, disk.files.keys.single);
  });

  Future<void> approveDay(WidgetTester tester) async {
    await _tap(tester, l10n.reviewTitle);
    await tester.tap(find.text(l10n.reviewApproveAll(7)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('review-finish')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('finish-continue')));
    await tester.pumpAndSettle();
  }

  bool enabled(WidgetTester tester, Key key) =>
      tester.widget<AppButton>(find.byKey(key)).onPressed != null;

  testWidgets('before approval: Excel opens the draft read-only or for '
      'editing, and "Paylaş" stays locked', (tester) async {
    final disk = _Disk();
    final share = _Share();
    await _pump(tester, disk: disk, share: share);
    final path = disk.files.keys.single;
    expect(enabled(tester, ResultView.shareKey), isFalse);
    expect(find.text(l10n.resultShareLocked), findsOneWidget);

    await tester.tap(find.byKey(ResultView.openExcelKey));
    await tester.pump();
    expect(share.calls, ['readOnly:$path']);
    expect(find.text(l10n.toastOpenReadOnly), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 3));

    await tester.tap(find.byKey(ResultView.editExcelKey));
    await tester.pump();
    expect(share.calls.last, 'edit:$path');
    expect(find.text(l10n.toastOpenEdit), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });

  testWidgets('after approval: editing is locked, "Paylaş" opens the menu, '
      'and each item acts on the approved file; nothing is sent', (
    tester,
  ) async {
    final disk = _Disk();
    final share = _Share();
    await _pump(tester, disk: disk, share: share);
    await approveDay(tester);
    expect(find.text(l10n.toastFileApproved), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 3));
    final path = disk.files.keys.single;
    expect(enabled(tester, ResultView.editExcelKey), isFalse);
    expect(enabled(tester, ResultView.openExcelKey), isTrue);
    expect(find.byKey(ResultView.shareMenuKey), findsNothing);

    Future<void> pick(ShareItem item, String toast) async {
      await tester.tap(find.byKey(ResultView.shareKey));
      await tester.pumpAndSettle();
      expect(find.byKey(ResultView.shareMenuKey), findsOneWidget);
      await tester.tap(find.byKey(ValueKey('share-${item.name}')));
      await tester.pump();
      expect(find.text(toast), findsOneWidget);
      expect(find.byKey(ResultView.shareMenuKey), findsNothing);
      await tester.pumpAndSettle(const Duration(seconds: 3));
    }

    await pick(ShareItem.reveal, l10n.toastRevealed);
    expect(share.calls.last, 'reveal:$path');
    await pick(ShareItem.copyFile, l10n.toastFileCopied);
    expect(share.calls.last, 'copy:$path');
    await pick(ShareItem.email, l10n.toastEmailDraft);
    expect(share.calls.sublist(share.calls.length - 2), [
      'copy:$path',
      'email:${l10n.emailSubject('2026-12-02')}|'
          '${l10n.emailBody('2026-12-02', 'Reytinq_2026-12-02.xlsx')}',
    ]);
    // The mail holds no names or amounts.
    expect(share.calls.last, isNot(contains('gasimova')));
    expect(share.calls.last, isNot(contains('2100')));
  });

  testWidgets('a share action that fails says why', (tester) async {
    await _pump(tester, share: _Share(fail: true));
    await tester.tap(find.byKey(ResultView.openExcelKey));
    await tester.pump();
    expect(find.text(l10n.failureShareAction), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });

  testWidgets('an amount changed in Excel shows as a red row when the '
      'review opens; it is approved only through dialog A and the approved '
      'file is written again', (tester) async {
    final disk = _Disk();
    final app = await _pump(tester, disk: disk);
    final ranking =
        (_container(tester).read(ratingControllerProvider) as RatingChecked)
            .checked
            .ranking;
    final gunel = ranking.rankedRows.firstWhere(
      (r) => r.displayName == 'gunel. gasimova',
    );
    disk.editInExcel({gunel.employeeId: Money.fromMinorUnits(201000)});

    await _tap(tester, l10n.reviewTitle);
    expect(find.text(l10n.toastFileReread(1)), findsOneWidget);
    final g = _row(tester, 'gunel. gasimova');
    expect(_session(tester).kind(g), ReviewKind.red);
    expect(_session(tester).shown(g), Money.fromMinorUnits(201000));
    final audit = await _audit(tester, app);
    expect(audit.last.$1, 'review_file_reread');
    expect(audit.last.$2['employee_ids'], [gunel.employeeId]);
    expect(audit.last.$2.containsKey('shown_minor'), isFalse);
    await tester.pumpAndSettle(const Duration(seconds: 3));

    // Opening again reads nothing new.
    await _tap(tester, l10n.reviewBack);
    await _tap(tester, l10n.reviewTitle);
    expect(find.text(l10n.toastFileReread(1)), findsNothing);

    await tester.tap(find.byKey(ValueKey('review-right-$g')));
    await tester.pumpAndSettle();
    await _key(tester, LogicalKeyboardKey.enter);
    await tester.tap(find.byKey(const ValueKey('allow-yes')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.reviewApproveAll(7)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('review-finish')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('finish-continue')));
    await tester.pumpAndSettle();
    expect(find.text(l10n.toastFileApproved), findsOneWidget);
    expect(disk.writes, 2, reason: 'the edited file was written again');
    final runs = await tester.runAsync(() => app.db.select(app.db.runs).get());
    expect(runs!.single.status, 'final');
    expect(runs.single.outputSha256, disk.files.values.single);
  });

  testWidgets('a change saved in Excel after the review stops "Bitir" and '
      'shows the new red row first', (tester) async {
    final disk = _Disk();
    final app = await _pump(tester, disk: disk);
    await _tap(tester, l10n.reviewTitle);
    await tester.tap(find.text(l10n.reviewApproveAll(7)));
    await tester.pumpAndSettle();
    final tural = _session(tester).model.right[_row(tester, 'tural. guliyev')];
    disk.editInExcel({tural.employeeId: Money.fromMinorUnits(100)});

    await tester.tap(find.byKey(const ValueKey('review-finish')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('finish-continue')));
    await tester.pumpAndSettle();
    expect(find.text(l10n.toastFileReread(1)), findsOneWidget);
    expect(find.text(l10n.toastFileApproved), findsNothing);
    expect(_session(tester).unresolvedRedCount, 1);
    expect(_session(tester).finished, isFalse);
    expect(
      tester
          .widget<AppButton>(find.byKey(const ValueKey('review-finish')))
          .onPressed,
      isNull,
    );
    final runs = await tester.runAsync(() => app.db.select(app.db.runs).get());
    expect(runs!.single.status, 'draft');
  });

  testWidgets('an edited file that cannot be read back is refused with the '
      'cell, and nothing is approved', (tester) async {
    final disk = _Disk();
    final app = await _pump(tester, disk: disk);
    await _tap(tester, l10n.reviewTitle);
    await tester.tap(find.text(l10n.reviewApproveAll(7)));
    await tester.pumpAndSettle();
    disk
      ..editInExcel(const {})
      ..excelRefusal = const EditedFileFailure(
        problem: EditedFileProblem.nameChanged,
        cell: 'B5',
      );
    await tester.tap(find.byKey(const ValueKey('review-finish')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('finish-continue')));
    await tester.pumpAndSettle();
    expect(find.text(l10n.failureEditedNameChanged('B5')), findsWidgets);
    final runs = await tester.runAsync(() => app.db.select(app.db.runs).get());
    expect(runs!.single.status, 'draft');
  });

  testWidgets('if the re-read cannot be audit-logged the review keeps the '
      'old amounts and the file is read again next time', (tester) async {
    final disk = _Disk();
    await _pump(tester, disk: disk, brokenAudit: true);
    final checked =
        (_container(tester).read(ratingControllerProvider) as RatingChecked);
    final oldSha = checked.output.file!.sha256;
    final top = checked.checked.ranking.rankedRows.first;
    disk.editInExcel({top.employeeId: Money.fromMinorUnits(100)});
    await _tap(tester, l10n.reviewTitle);
    expect(find.text(l10n.failureAuditWrite), findsOneWidget);
    expect(find.text(l10n.toastFileReread(1)), findsNothing);
    final now =
        (_container(tester).read(ratingControllerProvider) as RatingChecked);
    expect(now.output.file!.sha256, oldSha);
    expect(now.review!.unresolvedRedCount, 0);
  });

  group('Tarixçə: verify and corrected version (S30)', () {
    Future<void> approve(WidgetTester tester) async {
      await _tap(tester, l10n.reviewTitle);
      await tester.tap(find.text(l10n.reviewApproveAll(7)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('review-finish')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('finish-continue')));
      await tester.pumpAndSettle();
      expect(find.text(l10n.toastFileApproved), findsOneWidget);
    }

    Future<void> openHistory(WidgetTester tester) async {
      await tester.tap(find.text(l10n.navHistory));
      await tester.pumpAndSettle();
      expect(find.byType(HistoryPage), findsOneWidget);
    }

    testWidgets('"Bütövlüyü yoxla" shows every check green after an '
        'approval; a changed archive copy names the run and fails', (
      tester,
    ) async {
      final disk = _Disk();
      final app = await _pump(tester, disk: disk);
      await approve(tester);
      await openHistory(tester);

      await tester.tap(find.byKey(HistoryPage.verifyKey));
      await tester.pumpAndSettle();
      expect(find.text(l10n.integrityTitlePassed), findsOneWidget);
      expect(find.text(l10n.integrityDatabaseOk), findsOneWidget);
      expect(find.text(l10n.integrityTriggersOk), findsOneWidget);
      expect(find.text(l10n.integrityArchivesOk(1)), findsOneWidget);
      // The chain had every entry before the new `integrity_verified` one.
      final entries = (await tester.runAsync(
        () => app.db.select(app.db.auditLog).get(),
      ))!.length;
      expect(find.text(l10n.integrityAuditOk(entries - 1)), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('integrity-close')));
      await tester.pumpAndSettle();

      final result = disk.archiveHashes.keys.firstWhere(
        (p) => !p.contains('source_'),
      );
      disk.archiveHashes[result] = '0' * 64;
      // The exported working copy edited in Excel: information only.
      disk.files[disk.files.keys.single] = '1' * 64;
      await tester.tap(find.byKey(HistoryPage.verifyKey));
      await tester.pumpAndSettle();
      expect(find.text(l10n.integrityTitleFailed), findsOneWidget);
      expect(find.text(l10n.integrityArchivesBad(1, 1)), findsOneWidget);
      expect(
        find.text(
          l10n.integrityRunLine(
            '2026-12-02',
            1,
            l10n.integrityStateOk,
            l10n.integrityStateChanged,
          ),
        ),
        findsOneWidget,
      );
      expect(find.text(l10n.integrityExportTitle), findsOneWidget);
      expect(
        find.text(
          l10n.integrityExportLine('2026-12-02', 1, l10n.integrityStateChanged),
        ),
        findsOneWidget,
      );

      final rows = (await tester.runAsync(
        () => app.db.select(app.db.auditLog).get(),
      ))!;
      final verified = [
        for (final r in rows)
          if (r.actionCode == 'integrity_verified')
            (jsonDecode(r.metadataJson) as Map<String, Object?>)['passed'],
      ];
      expect(verified, [true, false]);
    });

    testWidgets('"Düzəliş edilmiş versiya yarat" opens Bugün in correction '
        'mode: another date is refused, the same date makes a v2 draft that '
        'supersedes v1, and v1 stays final', (tester) async {
      final app = await _pump(tester);
      await approve(tester);
      await openHistory(tester);
      final button = find.byKey(HistoryPage.correctionKey);
      expect(
        tester.widget<AppButton>(button).onPressed,
        isNull,
        reason: 'no row selected',
      );
      await tester.tap(find.byKey(const ValueKey('grid-row-0')));
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(find.byType(HistoryPage), findsNothing);
      expect(find.byKey(CorrectionBanner.bannerKey), findsOneWidget);
      expect(
        find.text(l10n.correctionBanner('2026-12-02', 1, 2)),
        findsOneWidget,
      );
      final container = _container(tester);
      expect(container.read(ratingControllerProvider), isA<RatingIdle>());

      await _tap(tester, l10n.ratingPickFile);
      await _tap(tester, '2026-12-01');
      expect(
        find.text(l10n.failureImportCorrectionDateMismatch),
        findsOneWidget,
      );
      expect(container.read(ratingControllerProvider), isA<RatingFailed>());

      await _tap(tester, l10n.ratingNewFile);
      await _tap(tester, l10n.ratingPickFile);
      await _tap(tester, '2026-12-02');
      await _tap(tester, l10n.previewContinue);
      expect(find.text(l10n.correctionTitle), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('correction-yes')));
      await tester.pumpAndSettle();

      final runs = (await tester.runAsync(
        () => app.db.select(app.db.runs).get(),
      ))!;
      final v1 = runs.singleWhere((r) => r.versionNo == 1);
      final v2 = runs.singleWhere((r) => r.versionNo == 2);
      expect(v1.status, 'final');
      expect(v2.status, 'draft');
      expect(v2.supersedesRunId, v1.id);
      expect(find.byKey(CorrectionBanner.bannerKey), findsOneWidget);

      // Approving v2 ends correction mode.
      await approve(tester);
      expect(container.read(correctionTargetProvider), isNull);
      expect(find.byKey(CorrectionBanner.bannerKey), findsNothing);

      // Now only v2 (approved last, so first) can be corrected; v1 cannot.
      await openHistory(tester);
      await tester.tap(find.byKey(const ValueKey('grid-row-1')));
      await tester.pumpAndSettle();
      expect(tester.widget<AppButton>(button).onPressed, isNull);
      await tester.tap(find.byKey(const ValueKey('grid-row-0')));
      await tester.pumpAndSettle();
      expect(tester.widget<AppButton>(button).onPressed, isNotNull);
    });

    testWidgets('an open, unapproved file on Bugün is closed only after a '
        'yes; only the latest version of a date can be corrected', (
      tester,
    ) async {
      await _pump(tester);
      await approve(tester);
      await _tap(tester, l10n.ratingNewFile);
      await _tap(tester, l10n.ratingPickFile);
      await _tap(tester, '2026-12-02');
      final container = _container(tester);
      expect(container.read(ratingControllerProvider), isA<RatingPreview>());

      await openHistory(tester);
      await tester.tap(find.byKey(const ValueKey('grid-row-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(HistoryPage.correctionKey));
      await tester.pumpAndSettle();
      expect(find.text(l10n.historyCorrectionCloseBody), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('correction-close-cancel')));
      await tester.pumpAndSettle();
      expect(find.byType(HistoryPage), findsOneWidget);
      expect(container.read(ratingControllerProvider), isA<RatingPreview>());
      expect(container.read(correctionTargetProvider), isNull);

      await tester.tap(find.byKey(HistoryPage.correctionKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('correction-close-yes')));
      await tester.pumpAndSettle();
      expect(container.read(ratingControllerProvider), isA<RatingIdle>());
      expect(container.read(correctionTargetProvider)?.nextVersion, 2);
      expect(find.byKey(CorrectionBanner.bannerKey), findsOneWidget);

      await tester.tap(find.byKey(CorrectionBanner.cancelKey));
      await tester.pumpAndSettle();
      expect(find.byKey(CorrectionBanner.bannerKey), findsNothing);
      expect(container.read(correctionTargetProvider), isNull);
    });
  });
}
