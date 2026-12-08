import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:finsoft_rating/app/app.dart';
import 'package:finsoft_rating/app/failure_l10n.dart';
import 'package:finsoft_rating/app/providers.dart';
import 'package:finsoft_rating/app/shell/step_strip.dart';
import 'package:finsoft_rating/app/startup.dart';
import 'package:finsoft_rating/application/ports/app_failure.dart';
import 'package:finsoft_rating/application/ports/clock.dart';
import 'package:finsoft_rating/application/ports/file_store.dart';
import 'package:finsoft_rating/application/ports/parser_profile.dart';
import 'package:finsoft_rating/application/ports/result_exporter.dart';
import 'package:finsoft_rating/application/ports/run_repository.dart';
import 'package:finsoft_rating/application/ports/sales_source.dart';
import 'package:finsoft_rating/application/use_cases/import_day.dart';
import 'package:finsoft_rating/data/audit/audit_log_service.dart';
import 'package:finsoft_rating/data/excel/excel_gate_failure.dart';
import 'package:finsoft_rating/data/repositories/drift_profile_repository.dart';
import 'package:finsoft_rating/features/rating/rating_controller.dart';
import 'package:finsoft_rating/features/rating/rating_state.dart';
import 'package:finsoft_rating/features/rating/widgets/drop_intake_view.dart';
import 'package:finsoft_rating/features/rating/widgets/loading_view.dart';
import 'package:finsoft_rating/features/rating/widgets/result_view.dart';
import 'package:finsoft_rating/widgets/app_button.dart';
import 'package:finsoft_rating/widgets/read_only_grid.dart';
import 'package:finsoft_rating/l10n/app_localizations.dart';
import 'package:finsoft_rating/theme/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';

final AppLocalizations l10n = lookupAppLocalizations(appLocale);
const String _pickedPath = '/mock/satis_2026-12.xlsx';
const String _fileName = 'satis_2026-12.xlsx';

/// Scripted sales source: it answers from the profile it is given, exactly
/// as the real reader would match headers, so the column-mapping round
/// trip is exercised end to end. Rows are fictional mock data.
final class _FakeSalesSource implements SalesSource {
  _FakeSalesSource(this.mode);

  /// `twoDates`, `noStatus`, `refused` or `wait`.
  String mode;
  int calls = 0;
  final Completer<void> gate = Completer<void>();

  static final Map<int, Map<String, String>> _headers = {
    1: {'A': 'Date', 'B': 'Employee', 'C': 'Status', 'D': 'Amount'},
  };

  @override
  Future<Result<SalesReading, AppFailure>> readDay({
    required String sourcePath,
    required ParserProfile profile,
    LocalDate? selectedDate,
    required String tempRootDir,
  }) async {
    calls++;
    if (mode == 'wait') await gate.future;
    if (mode == 'refused') {
      return const Err(
        ExcelGateFailure(code: ExcelGateFailureCode.extensionNotXlsx),
      );
    }
    if (!profile.aliasKeys(SalesColumn.employeeName).contains('employee')) {
      return Err(
        UnrecognizedLayoutFailure(
          problem: LayoutProblem.requiredColumnsNotFound,
          sheetName: 'Sheet1',
          sheetNames: const ['Sheet1'],
          foundHeadersByRow: _headers,
          expectedColumns: profile.columnAliases,
          missingColumns: const {
            SalesColumn.employeeName,
            SalesColumn.amount,
            SalesColumn.date,
          },
        ),
      );
    }
    final noStatus = mode == 'noStatus';
    RawSaleRow row(int i, String date, String name, int minor) => RawSaleRow(
      rowIndex: i,
      location: CellLocation(sheet: 'Sheet1', row: i),
      kind: RowKind.data,
      date: LocalDate.tryParse(date),
      rawDateText: date,
      employeeName: name,
      status: noStatus ? null : 'approved',
      amount: Money.fromMinorUnits(minor),
    );
    final rows = noStatus
        ? [row(2, '2026-12-02', 'nigar. aliyeva', 152050)]
        : [
            row(2, '2026-12-01', 'nigar. aliyeva', 100000),
            row(3, '2026-12-02', 'elchin. huseynov', 120000),
          ];
    final sha = 'b' * 64;
    return Ok(
      SalesReading(
        day: DayInput(
          selectedDate: selectedDate,
          rows: rows,
          structuralFlags: StructuralFlags(missingStatusColumn: noStatus),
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
          SalesColumn.amount: 'D',
        },
      ),
    );
  }
}

/// File store for widget tests: the scripted readings point at files that
/// do not exist, so hashing answers with the reading's hash (the real
/// re-hash is tested in `import_day_test.dart`), and deletes are recorded.
final class _FakeFileStore implements FileStore {
  final List<String> deleted = [];

  @override
  Future<Result<String, AppFailure>> sha256OfFile(String path) async =>
      Ok('b' * 64);

  @override
  Future<void> deleteTempFile(String tempPath) async => deleted.add(tempPath);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

/// Result writer that answers at once: widget tests run in a fake-async
/// zone where real file writes never finish (the real export is tested in
/// `confirm_and_export_failure_injection_test.dart`).
final class _InstantExporter implements ResultExporter {
  @override
  Future<Result<ExportResult, AppFailure>> export(ExportRequest r) async {
    final path = '${r.outputDir}/${r.baseName}.xlsx';
    return Ok(
      ExportResult(
        path: path,
        fileName: '${r.baseName}.xlsx',
        sha256: 'b' * 64,
        byteSize: 1,
      ),
    );
  }

  @override
  Future<Result<void, AppFailure>> verifyFile(
    ExportRequest request,
    String path,
  ) async => const Ok(null);

  @override
  Future<Result<Map<String, Money>, AppFailure>> readShownTotals(
    ExportRequest request,
    String path,
  ) async => const Ok({});
}

/// Starts the real app on a temp data folder (debug seed on), optionally
/// with a parser profile that does not match the mock headers.
Future<(StartedApp, _FakeSalesSource, _FakeFileStore)> _pump(
  WidgetTester tester, {
  String mode = 'twoDates',
  bool wrongProfile = false,
  List<String?> picks = const [_pickedPath],
}) async {
  final started = await tester.runAsync(() async {
    final dir = Directory.systemTemp.createTempSync('finsoft_intake_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final result = await AppStartup(
      dataDir: dir.path,
      seedMockRoster: true,
    ).run();
    final app = (result as Ok<StartedApp, StartupFailure>).value;
    if (wrongProfile) {
      final json = ParserProfile.defaultMockProfile().toJson()
        ..['columnAliases'] = <String, Object?>{
          'employeeName': ['Xodim'],
          'amount': ['Cəm'],
          'date': ['Gün'],
        };
      final profile =
          (ParserProfile.fromJson(json) as Ok<ParserProfile, Object>).value;
      final saved =
          await DriftProfileRepository(
            app.db,
            AuditLogService(app.db),
            const _Clock(),
          ).saveNewProfileVersion(
            name: 'default',
            configJson: jsonEncode(profile.toJson()),
            actor: AppStartup.systemActor,
          );
      expect(saved, isA<Ok<Object?, AppFailure>>());
    }
    return app;
  });
  addTearDown(() => tester.runAsync(started!.db.close));
  final source = _FakeSalesSource(mode);
  final files = _FakeFileStore();
  final queue = [...picks];
  await tester.binding.setSurfaceSize(const Size(1280, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        startupProvider.overrideWith((ref) async => Ok(started!)),
        salesSourceProvider.overrideWithValue(source),
        fileStoreProvider.overrideWithValue(files),
        resultExporterProvider.overrideWithValue(_InstantExporter()),
        pickXlsxFileProvider.overrideWithValue(
          () async => queue.isEmpty ? null : queue.removeAt(0),
        ),
      ],
      child: const FinSoftRatingApp(),
    ),
  );
  await tester.pumpAndSettle();
  return (started!, source, files);
}

final class _Clock implements Clock {
  const _Clock();
  @override
  DateTime nowUtc() => DateTime.utc(2026, 12, 2, 18);
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

const _drop = [StepStatus.active, StepStatus.future, StepStatus.future];
const _preview = [StepStatus.done, StepStatus.active, StepStatus.future];
const _result = [StepStatus.done, StepStatus.done, StepStatus.active];

List<StepStatus> _chips(WidgetTester tester) => tester
    .widgetList<StepChip>(find.byType(StepChip))
    .map((c) => c.status)
    .toList();

Future<int> _draftCount(WidgetTester tester) async {
  final container = _container(tester);
  final result = await tester.runAsync(
    () => container.read(runRepositoryProvider).findDraftRuns(),
  );
  return (result! as Ok<List<StoredRun>, AppFailure>).value.length;
}

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('idle shows the drop zone, the primary button and the hints', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text(l10n.ratingDropHint), findsOneWidget);
    expect(find.text(l10n.ratingOr), findsOneWidget);
    expect(find.widgetWithText(AppButton, l10n.ratingPickFile), findsOneWidget);
    expect(find.text(l10n.ratingFormatHint), findsOneWidget);
    expect(find.text(l10n.ratingNoFinalYet), findsOneWidget);
    expect(find.byIcon(AppIcons.upload), findsOneWidget);
    // The guide's dashed, striped zone is drawn by its own painter.
    expect(
      find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is DropZonePainter,
      ),
      findsOneWidget,
    );
    expect(
      tester.getSize(find.byKey(DropIntakeView.zoneKey)).height,
      greaterThanOrEqualTo(280),
    );
  });

  testWidgets('a cancelled picker stays idle and reads nothing', (
    tester,
  ) async {
    final (_, source, _) = await _pump(tester, picks: const [null]);
    await _tapText(tester, l10n.ratingPickFile);
    expect(find.text(l10n.ratingDropHint), findsOneWidget);
    expect(source.calls, 0);
  });

  testWidgets('picking a file with two dates asks for the date, then shows '
      'the preview; confirming runs the three steps and shows the result '
      'card; the review shows the checked day', (tester) async {
    await _pump(tester);
    await _tapText(tester, l10n.ratingPickFile);

    expect(find.text(l10n.ratingDateTitle), findsOneWidget);
    expect(find.text(l10n.ratingDatePrompt), findsOneWidget);
    expect(find.text('2026-12-01'), findsOneWidget);
    expect(find.text('2026-12-02'), findsOneWidget);
    expect(find.text(l10n.ratingFileLabel(_fileName)), findsOneWidget);
    expect(_chips(tester), _drop);

    await _tapText(tester, '2026-12-02');
    // Preview: nothing is checked or saved yet.
    expect(
      _container(tester).read(ratingControllerProvider),
      isA<RatingPreview>(),
    );
    expect(find.text(l10n.previewTitle), findsOneWidget);
    expect(find.text(_fileName), findsOneWidget);
    expect(find.text(l10n.previewDate('2026-12-02')), findsOneWidget);
    expect(find.text(l10n.previewRows(2)), findsOneWidget);
    expect(
      find.text(
        l10n.previewFound(
          [
            l10n.columnDate,
            l10n.columnEmployeeName,
            l10n.columnAmount,
          ].join(' · '),
        ),
      ),
      findsOneWidget,
    );
    expect(find.byType(ReadOnlyGrid), findsOneWidget);
    expect(find.text('nigar. aliyeva'), findsOneWidget);
    expect(find.text('elchin. huseynov'), findsOneWidget);
    final money = _container(tester).read(moneyFormatterProvider);
    expect(
      find.text(money.format(Money.fromMinorUnits(120000))),
      findsOneWidget,
    );
    expect(find.text(l10n.gridCreateFilter), findsNothing, reason: 'no footer');
    expect(find.text(l10n.previewWrongFile), findsOneWidget);
    expect(_chips(tester), _preview);
    expect(await _draftCount(tester), 0);

    await _tapText(tester, l10n.previewContinue);
    final state = _container(tester).read(ratingControllerProvider);
    expect(state, isA<RatingChecked>());
    final checked = (state as RatingChecked).checked;
    expect(checked.stage, ImportStage.ready);
    expect(await _draftCount(tester), 1);

    // Result card.
    expect(_chips(tester), _result);
    expect(find.text(l10n.resultFileReady), findsOneWidget);
    expect(
      find.text(l10n.resultFileName('${l10n.exportFileNamePrefix}_2026-12-02')),
      findsOneWidget,
    );
    final total = money.format(
      checked.ranking.rankedRows.fold(
        Money.zero,
        (sum, row) => sum + row.total,
      ),
    );
    expect(
      find.text(l10n.resultSummary(checked.ranking.rankedRows.length, total)),
      findsOneWidget,
    );
    expect(find.text(l10n.statusNotApproved), findsOneWidget);
    expect(
      _inPill(ResultView.blockingPillKey, l10n.resultBlockingCount(0)),
      findsOneWidget,
    );
    // A ready day counts the review's open rows: nigar. aliyeva has only
    // another date, the other 10 employees have no sales.
    expect(
      _inPill(ResultView.warnPillKey, l10n.resultWarnCount(11)),
      findsOneWidget,
    );
    // S26: the draft file exists, so Excel can open it; sharing waits for
    // the approval.
    for (final (label, active) in [
      (l10n.resultOpenExcel, true),
      (l10n.resultEditExcel, true),
      (l10n.resultShareLocked, false),
    ]) {
      final button = tester.widget<AppButton>(
        find.widgetWithText(AppButton, label),
      );
      expect(button.onPressed != null, active, reason: label);
    }

    // Review: the two-file comparison, Bugün stays active, no strip,
    // header names the review.
    await _tapText(tester, l10n.reviewTitle);
    expect(find.text(l10n.headerTitle(l10n.reviewTitle)), findsOneWidget);
    expect(find.byType(StepStrip), findsNothing);
    expect(find.text(l10n.reviewHeading('2026-12-02')), findsOneWidget);
    expect(find.text(l10n.reviewTagOriginal), findsOneWidget);
    expect(find.text(l10n.reviewTagFinal), findsOneWidget);

    await _tapText(tester, l10n.reviewBack);
    expect(find.text(l10n.resultFileReady), findsOneWidget);
    expect(_chips(tester), _result);

    await _tapText(tester, l10n.ratingNewFile);
    expect(find.text(l10n.ratingDropHint), findsOneWidget);
  });

  testWidgets('the loading stage shows each real step for 750 ms: done '
      'lines have a check, the active line a spinner, waiting lines '
      'nothing', (tester) async {
    await _pump(tester, mode: 'noStatus');
    await _tapText(tester, l10n.ratingPickFile);
    expect(find.text(l10n.previewTitle), findsOneWidget);

    await tester.tap(find.text(l10n.previewContinue));
    await tester.pump();
    List<LoadingLineStatus> lines() => tester
        .widgetList<LoadingLine>(find.byType(LoadingLine))
        .map((l) => l.status)
        .toList();
    expect(find.text(l10n.loadingReadFile), findsOneWidget);
    expect(find.text(l10n.loadingMatchNames), findsOneWidget);
    expect(find.text(l10n.loadingCheckTotals), findsOneWidget);
    expect(lines(), [
      LoadingLineStatus.active,
      LoadingLineStatus.waiting,
      LoadingLineStatus.waiting,
    ]);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(_chips(tester), _result);

    await tester.pump(const Duration(milliseconds: 749));
    expect(lines().first, LoadingLineStatus.active);
    await tester.pump(const Duration(milliseconds: 1));
    expect(lines(), [
      LoadingLineStatus.done,
      LoadingLineStatus.active,
      LoadingLineStatus.waiting,
    ]);
    expect(find.byIcon(AppIcons.check), findsWidgets);
    await tester.pump(const Duration(milliseconds: 750));
    expect(lines(), [
      LoadingLineStatus.done,
      LoadingLineStatus.done,
      LoadingLineStatus.active,
    ]);
    await tester.pump(const Duration(milliseconds: 750));
    await tester.pump();
    expect(find.byType(LoadingLine), findsNothing);
    expect(find.text(l10n.resultFileLabel), findsOneWidget);
  });

  testWidgets('"Yanlış fayl" returns to the drop stage, deletes the staged '
      'copy and saves nothing', (tester) async {
    final (_, _, files) = await _pump(tester, mode: 'noStatus');
    await _tapText(tester, l10n.ratingPickFile);
    expect(find.text(l10n.previewTitle), findsOneWidget);

    await _tapText(tester, l10n.previewWrongFile);
    expect(find.text(l10n.ratingDropHint), findsOneWidget);
    expect(files.deleted, hasLength(1));
    expect(await _draftCount(tester), 0);
    expect(_chips(tester), _drop);
  });

  testWidgets('the output name can be renamed: only safe characters stay '
      'and an empty name keeps the old one', (tester) async {
    await _pump(tester, mode: 'noStatus');
    await _tapText(tester, l10n.ratingPickFile);
    await _tapText(tester, l10n.previewContinue);
    final original = l10n.resultFileName(
      '${l10n.exportFileNamePrefix}_2026-12-02',
    );
    expect(find.text(original), findsOneWidget);

    await tester.tap(find.byTooltip(l10n.resultRename));
    await tester.pump();
    final field = find.byKey(const ValueKey('result-rename-field'));
    expect(field, findsOneWidget);
    expect(tester.getSize(field).width, 230);
    await tester.enterText(field, 'Dekabr/hesabat');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(find.text(l10n.resultFileName('Dekabrhesabat')), findsOneWidget);
    expect(
      (_container(tester).read(ratingControllerProvider) as RatingChecked)
          .outputBaseName,
      'Dekabrhesabat',
    );

    await tester.tap(find.byTooltip(l10n.resultRename));
    await tester.pump();
    await tester.enterText(field, '   ');
    await tester.tap(find.byTooltip(l10n.resultRenameSave));
    await tester.pump();
    expect(find.text(l10n.resultFileName('Dekabrhesabat')), findsOneWidget);
  });

  testWidgets('an unrecognized layout shows found vs expected headers; the '
      'mapping dialog saves a new profile version and re-imports', (
    tester,
  ) async {
    final (started, source, _) = await _pump(tester, wrongProfile: true);
    await _tapText(tester, l10n.ratingPickFile);

    expect(find.text(l10n.ratingLayoutTitle), findsOneWidget);
    expect(find.text(l10n.ratingLayoutFoundHeaders), findsOneWidget);
    expect(find.text(l10n.ratingLayoutExpected), findsOneWidget);
    expect(find.textContaining('Employee'), findsWidgets);
    expect(find.textContaining('Xodim'), findsOneWidget);
    expect(source.calls, 1);

    await _tapText(tester, l10n.ratingMapColumns);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(l10n.mappingHint), findsOneWidget);

    // Saving with nothing chosen is refused inside the dialog.
    await _tapText(tester, l10n.mappingSave);
    expect(find.text(l10n.failureMappingRequiredMissing), findsOneWidget);
    expect(source.calls, 1);

    Future<void> choose(
      SalesColumn column,
      String header,
      String letter,
    ) async {
      await tester.tap(find.byKey(ValueKey('mapping-${column.name}')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(l10n.columnHeaderOption(header, letter, 1)).last,
      );
      await tester.pumpAndSettle();
    }

    await choose(SalesColumn.employeeName, 'Employee', 'B');
    await choose(SalesColumn.amount, 'Amount', 'D');
    await choose(SalesColumn.date, 'Date', 'A');
    await choose(SalesColumn.status, 'Status', 'C');
    await _tapText(tester, l10n.mappingSave);

    expect(find.byType(AlertDialog), findsNothing);
    expect(source.calls, 2, reason: 're-imported with the new profile');
    expect(find.text(l10n.ratingDateTitle), findsOneWidget);
    final versions = await tester.runAsync(
      () => started.db.select(started.db.parserProfiles).get(),
    );
    expect(versions, hasLength(3));
    expect(versions!.where((v) => v.isActive == 1).single.versionNo, 3);
  });

  testWidgets('a missing status column is listed in the review and is '
      'confirmed with a yes in a pop-up, no reason (A-028)', (tester) async {
    await _pump(tester, mode: 'noStatus');
    await _tapText(tester, l10n.ratingPickFile);
    await _tapText(tester, l10n.previewContinue);
    expect(
      _inPill(ResultView.warnPillKey, l10n.resultWarnCount(1)),
      findsOneWidget,
    );
    await _tapText(tester, l10n.reviewTitle);

    final title = l10n.issueMissingStatusColumn;
    expect(find.text(title), findsOneWidget);
    expect(find.text(l10n.issuesConfirmHeading(1)), findsOneWidget);
    expect(find.byType(TextField), findsNothing, reason: 'no reason field');

    // "Ləğv et" answers no: nothing changes.
    await _tapText(tester, l10n.issueActionConfirm);
    expect(find.text(l10n.sureTitle), findsOneWidget);
    expect(find.text(l10n.sureConfirmBody(title)), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sure-cancel')));
    await tester.pumpAndSettle();
    expect(find.text(title), findsOneWidget);

    await _tapText(tester, l10n.issueActionConfirm);
    await tester.tap(find.byKey(const ValueKey('sure-yes')));
    await tester.pumpAndSettle();
    expect(find.text(title), findsNothing);
    final state = _container(tester).read(ratingControllerProvider);
    expect((state as RatingChecked).checked.stage, ImportStage.ready);
    expect(state.review, isNotNull);
    expect(state.checked.resolutions.single.reason, userConfirmedReason);
    expect(find.text(l10n.reviewTagFinal), findsOneWidget);
    expect(find.text(l10n.headerTitle(l10n.reviewTitle)), findsOneWidget);
  });

  testWidgets('a refused file shows its localized reason and another file '
      'can be chosen', (tester) async {
    final (_, source, _) = await _pump(
      tester,
      mode: 'refused',
      picks: const [_pickedPath, _pickedPath],
    );
    await _tapText(tester, l10n.ratingPickFile);

    expect(find.text(l10n.ratingFailedTitle), findsOneWidget);
    expect(
      find.text(
        failureMessage(
          l10n,
          const ExcelGateFailure(code: ExcelGateFailureCode.extensionNotXlsx),
        ),
      ),
      findsOneWidget,
    );
    source.mode = 'twoDates';
    await _tapText(tester, l10n.ratingChooseAnother);
    expect(find.text(l10n.ratingDateTitle), findsOneWidget);
  });

  testWidgets('while checking, progress is shown and a second file is '
      'ignored', (tester) async {
    final (_, source, _) = await _pump(tester, mode: 'wait');
    final controller = _container(
      tester,
    ).read(ratingControllerProvider.notifier);
    unawaited(controller.importFile(_pickedPath));
    await tester.pump();
    expect(find.text(l10n.ratingChecking), findsOneWidget);
    expect(find.text(l10n.ratingCheckingDetail(_fileName)), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    await controller.importFile('/mock/other.xlsx');
    expect(source.calls, 1);

    source
      ..mode = 'twoDates'
      ..gate.complete();
    await tester.pumpAndSettle();
    expect(find.text(l10n.ratingDateTitle), findsOneWidget);
  });

  testWidgets('a drop with several files or none keeps the page idle with a '
      'note', (tester) async {
    final (_, source, _) = await _pump(tester);
    final controller = _container(
      tester,
    ).read(ratingControllerProvider.notifier);
    await controller.filesDropped(['/a.xlsx', '/b.xlsx']);
    await tester.pumpAndSettle();
    expect(find.text(l10n.ratingDropInvalid), findsOneWidget);
    await controller.filesDropped(const []);
    await tester.pumpAndSettle();
    expect(find.text(l10n.ratingDropInvalid), findsOneWidget);
    expect(source.calls, 0);

    await controller.filesDropped(['/one.xlsx']);
    await tester.pumpAndSettle();
    expect(find.text(l10n.ratingDateTitle), findsOneWidget);
  });
}

Finder _inPill(Key pill, String text) =>
    find.descendant(of: find.byKey(pill), matching: find.text(text));
