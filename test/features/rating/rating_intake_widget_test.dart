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
import 'package:finsoft_rating/application/ports/parser_profile.dart';
import 'package:finsoft_rating/application/ports/sales_source.dart';
import 'package:finsoft_rating/application/use_cases/import_day.dart';
import 'package:finsoft_rating/data/audit/audit_log_service.dart';
import 'package:finsoft_rating/data/excel/excel_gate_failure.dart';
import 'package:finsoft_rating/data/repositories/drift_profile_repository.dart';
import 'package:finsoft_rating/features/rating/rating_controller.dart';
import 'package:finsoft_rating/features/rating/rating_state.dart';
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

/// Starts the real app on a temp data folder (debug seed on), optionally
/// with a parser profile that does not match the mock headers.
Future<(StartedApp, _FakeSalesSource)> _pump(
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
  final queue = [...picks];
  await tester.binding.setSurfaceSize(const Size(1280, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        startupProvider.overrideWith((ref) async => Ok(started!)),
        salesSourceProvider.overrideWithValue(source),
        pickXlsxFileProvider.overrideWithValue(
          () async => queue.isEmpty ? null : queue.removeAt(0),
        ),
      ],
      child: const FinSoftRatingApp(),
    ),
  );
  await tester.pumpAndSettle();
  return (started!, source);
}

final class _Clock implements Clock {
  const _Clock();
  @override
  DateTime nowUtc() => DateTime.utc(2026, 12, 2, 18);
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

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
    expect(
      find.widgetWithText(FilledButton, l10n.ratingPickFile),
      findsOneWidget,
    );
    expect(find.text(l10n.ratingFormatHint), findsOneWidget);
    expect(find.text(l10n.ratingNoFinalYet), findsOneWidget);
  });

  testWidgets('a cancelled picker stays idle and reads nothing', (
    tester,
  ) async {
    final (_, source) = await _pump(tester, picks: const [null]);
    await _tapText(tester, l10n.ratingPickFile);
    expect(find.text(l10n.ratingDropHint), findsOneWidget);
    expect(source.calls, 0);
  });

  testWidgets('picking a file with two dates asks for the date; choosing one '
      'shows the checked day with its saved draft', (tester) async {
    await _pump(tester);
    await _tapText(tester, l10n.ratingPickFile);

    expect(find.text(l10n.ratingDateTitle), findsOneWidget);
    expect(find.text(l10n.ratingDatePrompt), findsOneWidget);
    expect(find.text('2026-12-01'), findsOneWidget);
    expect(find.text('2026-12-02'), findsOneWidget);
    expect(find.text(l10n.ratingFileLabel(_fileName)), findsOneWidget);

    await _tapText(tester, '2026-12-02');
    final state = _container(tester).read(ratingControllerProvider);
    expect(state, isA<RatingChecked>());
    expect(find.text(l10n.ratingRunDate('2026-12-02')), findsOneWidget);
    expect(find.text(l10n.ratingDraftSaved('2026-12-02')), findsOneWidget);
    final checked = (state as RatingChecked).checked;
    final stageText = switch (checked.stage) {
      ImportStage.blocked => l10n.stageBlocked,
      ImportStage.needsConfirmation => l10n.stageNeedsConfirmation,
      ImportStage.ready => l10n.stageReady,
    };
    expect(find.text(stageText), findsOneWidget);
    expect(checked.stage, ImportStage.ready);
    expect(
      tester.widgetList<StepChip>(find.byType(StepChip)).map((c) => c.status),
      [StepStatus.done, StepStatus.active, StepStatus.future],
    );
    expect(find.byIcon(AppIcons.check), findsOneWidget);

    await _tapText(tester, l10n.ratingNewFile);
    expect(find.text(l10n.ratingDropHint), findsOneWidget);
  });

  testWidgets('an unrecognized layout shows found vs expected headers; the '
      'mapping dialog saves a new profile version and re-imports', (
    tester,
  ) async {
    final (started, source) = await _pump(tester, wrongProfile: true);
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

  testWidgets('a missing status column asks for a reasoned confirmation', (
    tester,
  ) async {
    await _pump(tester, mode: 'noStatus');
    await _tapText(tester, l10n.ratingPickFile);

    expect(find.text(l10n.missingStatusTitle), findsOneWidget);
    expect(find.text(l10n.missingStatusBody), findsOneWidget);
    expect(find.text(l10n.stageNeedsConfirmation), findsOneWidget);

    await _tapText(tester, l10n.actionConfirm);
    expect(find.text(l10n.reasonRequired), findsOneWidget);
    expect(find.text(l10n.stageNeedsConfirmation), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, l10n.reasonLabel),
      'Bu hesabatda status sütunu olmur',
    );
    await _tapText(tester, l10n.actionConfirm);
    expect(find.text(l10n.missingStatusTitle), findsNothing);
    expect(find.text(l10n.stageReady), findsOneWidget);
  });

  testWidgets('a refused file shows its localized reason and another file '
      'can be chosen', (tester) async {
    final (_, source) = await _pump(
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
    final (_, source) = await _pump(tester, mode: 'wait');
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
    final (_, source) = await _pump(tester);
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
