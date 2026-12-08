import 'package:finsoft_rating/app/money_formatter.dart';
import 'package:finsoft_rating/app/providers.dart';
import 'package:finsoft_rating/application/ports/app_failure.dart';
import 'package:finsoft_rating/application/ports/run_repository.dart';
import 'package:finsoft_rating/application/ports/share_actions.dart';
import 'package:finsoft_rating/features/history/history_page.dart';
import 'package:finsoft_rating/l10n/app_localizations.dart';
import 'package:finsoft_rating/theme/app_theme.dart';
import 'package:finsoft_rating/theme/tokens.dart';
import 'package:finsoft_rating/widgets/app_pill.dart';
import 'package:finsoft_rating/widgets/app_toast.dart';
import 'package:finsoft_rating/widgets/read_only_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';

final AppLocalizations l10n = lookupAppLocalizations(appLocale);

/// Only `listRuns` is used by the page.
final class _Runs implements RunRepository {
  _Runs(this.result);

  final Result<List<StoredRun>, AppFailure> result;

  @override
  Future<Result<List<StoredRun>, AppFailure>> listRuns() async => result;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Share implements ShareActions {
  _Share({this.fail = false});

  final bool fail;
  final List<String> calls = [];

  @override
  Future<Result<void, ShareFailure>> openReadOnly(String path) async {
    calls.add('readOnly:$path');
    return fail
        ? const Err(ShareFailure(code: ShareFailureCode.launchFailed))
        : const Ok(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

RunReviewSummary _review({
  int warn = 0,
  int fixed = 0,
  int allowed = 0,
  int decisions = 0,
  int shown = 125050,
}) => RunReviewSummary(
  warnCount: warn,
  fixedRedCount: fixed,
  allowedRedCount: allowed,
  decisionCount: decisions,
  shownTotalMinor: shown,
);

StoredRun _run(
  String id,
  String date,
  int hour, {
  int version = 1,
  RunReviewSummary? review,
  RunStatus status = RunStatus.finalized,
}) => StoredRun(
  id: id,
  runDate: LocalDate.tryParse(date)!,
  versionNo: version,
  status: status,
  sourceSha256: 'a' * 64,
  parserProfileId: 'p',
  grandTotalMinor: 125050,
  rowsRead: 3,
  rowsApproved: 3,
  createdAt: DateTime.utc(2026, 12, 1),
  outputPath: 'C:\\Mock\\Reytinq\\Reytinq_$id.xlsx',
  archiveOutputPath: 'C:\\Mock\\archive\\$id.xlsx',
  finalizedAt: DateTime.utc(2026, 12, 1, hour),
  review: review,
);

final _mockRuns = [
  _run('plain', '2026-11-01', 1, review: _review()),
  _run('warn', '2026-11-02', 2, review: _review(warn: 2, decisions: 1)),
  _run('fixed', '2026-11-03', 3, review: _review(fixed: 1)),
  _run('allowed', '2026-12-01', 4, review: _review(allowed: 2, shown: 99)),
  _run('v2', '2026-11-03', 5, version: 2, review: _review()),
  _run('draft', '2026-12-02', 6, status: RunStatus.draft),
];

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  List<StoredRun>? runs,
  Result<List<StoredRun>, AppFailure>? result,
  _Share? share,
}) async {
  await tester.binding.setSurfaceSize(const Size(1300, 800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        runRepositoryProvider.overrideWithValue(
          _Runs(result ?? Ok(runs ?? _mockRuns)),
        ),
        shareActionsProvider.overrideWithValue(share ?? _Share()),
        moneyFormatterProvider.overrideWithValue(const MoneyFormatter()),
      ],
      child: MaterialApp(
        theme: buildAppTheme(),
        locale: appLocale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const Scaffold(body: SingleChildScrollView(child: HistoryPage())),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(HistoryPage)));
}

/// Texts of [column] in the visible rows, top to bottom.
List<String> _column(WidgetTester tester, int column) => [
  for (final row in tester.widgetList(
    find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('grid-row-'),
    ),
  ))
    _cellText(tester, row.key!, column),
];

String _cellText(WidgetTester tester, Key rowKey, int column) {
  final cells = find.descendant(
    of: find.byKey(rowKey),
    matching: find.byType(Row),
  );
  final row = tester.widget<Row>(cells.first);
  final cell = find.descendant(
    of: find.byWidget(row.children[column]),
    matching: find.byType(Text),
  );
  return cell.evaluate().isEmpty ? '' : tester.widget<Text>(cell.first).data!;
}

Future<void> _pickStatus(WidgetTester tester, String label) async {
  await tester.tap(find.byKey(HistoryPage.statusFilterKey));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('final runs only, the latest finished first, with the '
      'guide\'s columns, counts, pills and the filtered count', (tester) async {
    await _pump(tester);
    for (final header in [
      l10n.historyColDate,
      l10n.historyColFile,
      l10n.historyColTotal,
      l10n.historyColWarn,
      l10n.historyColFixed,
      l10n.historyColAllowed,
      l10n.historyColStatus,
    ]) {
      expect(find.text(header), findsOneWidget);
    }
    expect(find.text(l10n.historyOnlyDifferences), findsOneWidget);
    expect(find.text(l10n.historyOnlyAllowedRed), findsOneWidget);
    expect(find.text(l10n.historyDateHint), findsOneWidget);
    // Montserrat has no ⚠ or ✕: they are icons in the header and label.
    final header = find.byKey(ReadOnlyGrid.headerKey);
    expect(
      find.descendant(of: header, matching: find.byIcon(AppIcons.warn)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: header, matching: find.byIcon(AppIcons.xcircle)),
      findsNWidgets(2),
    );
    expect(find.byKey(const ValueKey('history-check-icon-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('history-check-icon-1')), findsOneWidget);
    expect(find.textContaining('⚠'), findsNothing);
    expect(find.textContaining('✕'), findsNothing);

    expect(_column(tester, 0), [
      '2026-11-03',
      '2026-12-01',
      '2026-11-03',
      '2026-11-02',
      '2026-11-01',
    ]);
    expect(_column(tester, 1).first, 'Reytinq_v2.xlsx');
    expect(_column(tester, 3), ['0', '0', '0', '2', '0']);
    expect(_column(tester, 4), ['0', '0', '1', '0', '0']);
    const money = MoneyFormatter();
    expect(_column(tester, 2)[1], money.formatMinor(99));
    expect(_column(tester, 2)[0], money.formatMinor(125050));
    expect(find.text(l10n.gridTotalItems(5)), findsOneWidget);

    AppPill pill(String label) => tester.widget<AppPill>(
      find.byWidgetPredicate((w) => w is AppPill && w.label == label),
    );
    expect(pill(l10n.historyStatusApproved).variant, AppPillVariant.ok);
    expect(pill(l10n.historyStatusAllowedRed).variant, AppPillVariant.err);
    final notes = tester.widgetList<AppPill>(
      find.byWidgetPredicate(
        (w) => w is AppPill && w.label == l10n.historyStatusWithNotes,
      ),
    );
    expect(notes.map((p) => p.variant), [
      AppPillVariant.warn,
      AppPillVariant.warn,
    ]);
    expect(
      pill(l10n.historyStatusCorrectionVersion(2)).variant,
      AppPillVariant.warn,
    );
    // ✕ İcazəli > 0 is an err pill with the number; 0 stays plain text.
    final count = tester.widget<AppPill>(
      find.byWidgetPredicate((w) => w is AppPill && w.label == '2'),
    );
    expect(count.variant, AppPillVariant.err);
    expect(find.byType(AppPill), findsNWidgets(6));
  });

  testWidgets('the checkboxes, the date input and the status dropdown '
      'filter live and combine; no match shows "Nəticə tapılmadı"', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.byKey(HistoryPage.onlyDifferencesKey));
    await tester.pumpAndSettle();
    expect(_column(tester, 0), ['2026-12-01', '2026-11-03', '2026-11-02']);
    expect(find.text(l10n.gridTotalItems(3)), findsOneWidget);

    await tester.tap(find.byKey(HistoryPage.onlyAllowedRedKey));
    await tester.pumpAndSettle();
    expect(_column(tester, 0), ['2026-12-01']);

    await tester.tap(find.byKey(HistoryPage.onlyDifferencesKey));
    await tester.tap(find.byKey(HistoryPage.onlyAllowedRedKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(HistoryPage.dateFilterKey), '2026-11');
    await tester.pumpAndSettle();
    expect(_column(tester, 0), [
      '2026-11-03',
      '2026-11-03',
      '2026-11-02',
      '2026-11-01',
    ]);

    await _pickStatus(tester, l10n.historyStatusCorrection);
    expect(_column(tester, 1), ['Reytinq_v2.xlsx']);
    await _pickStatus(tester, l10n.historyStatusWithNotes);
    expect(_column(tester, 1), ['Reytinq_fixed.xlsx', 'Reytinq_warn.xlsx']);

    await tester.enterText(find.byKey(HistoryPage.dateFilterKey), '2025');
    await tester.pumpAndSettle();
    expect(find.text(l10n.gridNoResults), findsOneWidget);
    expect(find.text(l10n.gridTotalItems(0)), findsOneWidget);

    await tester.enterText(find.byKey(HistoryPage.dateFilterKey), '');
    await _pickStatus(tester, l10n.historyStatusAll);
    expect(find.text(l10n.gridTotalItems(5)), findsOneWidget);
  });

  testWidgets('the open button opens the archived result read-only; a '
      'failure says why', (tester) async {
    final share = _Share();
    await _pump(tester, share: share);
    await tester.tap(find.byKey(HistoryPage.openKey('allowed')));
    await tester.pump();
    expect(share.calls, ['readOnly:C:\\Mock\\archive\\allowed.xlsx']);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(HistoryPage)),
    );
    expect(container.read(toastProvider)?.text, l10n.toastOpenReadOnly);

    final failing = _Share(fail: true);
    await _pump(tester, share: failing);
    await tester.tap(find.byKey(HistoryPage.openKey('plain')));
    await tester.pump();
    expect(
      ProviderScope.containerOf(
        tester.element(find.byType(HistoryPage)),
      ).read(toastProvider)?.text,
      isNot(l10n.toastOpenReadOnly),
    );
  });

  testWidgets('no final run yet, a run without a stored summary, and a '
      'database failure', (tester) async {
    await _pump(
      tester,
      runs: [_run('d', '2026-12-02', 1, status: RunStatus.draft)],
    );
    expect(find.text(l10n.historyEmpty), findsOneWidget);

    await _pump(tester, runs: [_run('old', '2026-10-01', 1)]);
    expect(_column(tester, 3), [l10n.historyNoCount]);
    expect(find.text(l10n.historyStatusApproved), findsOneWidget);

    await _pump(
      tester,
      result: const Err(
        RunFailure(code: RunFailureCode.databaseError, detailCode: 'x'),
      ),
    );
    expect(find.text(l10n.failureDatabase), findsOneWidget);
  });
}
