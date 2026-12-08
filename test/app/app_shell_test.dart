import 'dart:async';
import 'dart:io';
import 'dart:ui' show PlatformDispatcher;

import 'package:finsoft_rating/app/app.dart';
import 'package:finsoft_rating/app/error_boundary.dart';
import 'package:finsoft_rating/app/providers.dart';
import 'package:finsoft_rating/app/startup.dart';
import 'package:finsoft_rating/app/shell/app_sidebar.dart';
import 'package:finsoft_rating/app/shell/header_bar.dart';
import 'package:finsoft_rating/app/shell/step_strip.dart';
import 'package:finsoft_rating/application/ports/clock.dart';
import 'package:finsoft_rating/features/employees/employees_page.dart';
import 'package:finsoft_rating/features/history/history_page.dart';
import 'package:finsoft_rating/features/rating/rating_page.dart';
import 'package:finsoft_rating/features/rating/rating_state.dart';
import 'package:finsoft_rating/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:finsoft_rating/theme/tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';

final AppLocalizations l10n = lookupAppLocalizations(appLocale);

/// Runs the real startup against a temp data folder (outside the fake async
/// zone, because it does file IO), then pumps the app with that outcome.
Future<StartedApp> _pumpStartedApp(
  WidgetTester tester, {
  bool seed = true,
}) async {
  final started = await tester.runAsync(() async {
    final dir = Directory.systemTemp.createTempSync('finsoft_shell_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final result = await AppStartup(
      dataDir: dir.path,
      seedMockRoster: seed,
    ).run();
    return switch (result) {
      Ok(:final value) => value,
      Err(:final error) => fail('startup failed: $error'),
    };
  });
  addTearDown(() => tester.runAsync(started!.db.close));
  await tester.binding.setSurfaceSize(initialWindowSize);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        startupProvider.overrideWith((ref) async => Ok(started!)),
        clockProvider.overrideWithValue(const _NoonClock()),
      ],
      child: const FinSoftRatingApp(),
    ),
  );
  await tester.pumpAndSettle();
  return started!;
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

/// Noon UTC keeps the local work day the same in every time zone.
final class _NoonClock implements Clock {
  const _NoonClock();
  @override
  DateTime nowUtc() => DateTime.utc(2026, 12, 2, 12);
}

void main() {
  testWidgets('the shell: a 230 px primary sidebar with logo, user card, '
      'group and the three pages in guide order, all from the ARB file', (
    tester,
  ) async {
    await _pumpStartedApp(tester);

    expect(find.byType(NavigationRail), findsNothing);
    final sidebar = find.byType(AppSidebar);
    expect(tester.getSize(sidebar).width, AppSizes.sidebarWidth);
    final deco =
        tester
                .widget<DecoratedBox>(
                  find
                      .descendant(
                        of: sidebar,
                        matching: find.byType(DecoratedBox),
                      )
                      .first,
                )
                .decoration
            as BoxDecoration;
    expect(deco.color, AppColors.primary);
    expect(deco.boxShadow, AppShadows.sidebar);

    expect(find.text(l10n.shellLogo), findsOneWidget);
    expect(find.text(l10n.shellUserName), findsOneWidget);
    expect(find.text(l10n.shellUserRole), findsOneWidget);
    expect(find.text(l10n.shellWorkDay('02-12-2026')), findsOneWidget);
    final group = tester.widget<Text>(find.text(l10n.shellGroup));
    expect(group.style!.color, AppColors.gold);
    expect(find.text(l10n.shellExit), findsOneWidget);

    final today = tester.getTopLeft(find.text(l10n.navRating)).dy;
    final history = tester.getTopLeft(find.text(l10n.navHistory)).dy;
    final staff = tester.getTopLeft(find.text(l10n.navEmployees)).dy;
    expect(today < history && history < staff, isTrue);
    for (final label in [l10n.navRating, l10n.navHistory, l10n.navEmployees]) {
      final item = find.ancestor(
        of: find.text(label),
        matching: find.byType(SidebarItem),
      );
      expect(tester.getSize(item).height, AppSizes.subItemHeight);
    }

    expect(find.byType(RatingPage), findsOneWidget);
    expect(tester.widget<Title>(find.byType(Title)).title, l10n.appTitle);
  });

  testWidgets('the active page item is chip blue and bold; the header names '
      'the page; the step strip shows on Bugün only', (tester) async {
    await _pumpStartedApp(tester);

    void expectActive(String label) {
      for (final other in [
        l10n.navRating,
        l10n.navHistory,
        l10n.navEmployees,
      ]) {
        final item = tester.widget<SidebarItem>(
          find.ancestor(
            of: find.text(other),
            matching: find.byType(SidebarItem),
          ),
        );
        expect(item.active, other == label, reason: other);
        final style = tester.widget<Text>(find.text(other)).style!;
        expect(
          style.fontWeight,
          other == label ? FontWeight.bold : FontWeight.normal,
          reason: other,
        );
      }
      final deco =
          tester
                  .widget<DecoratedBox>(
                    find
                        .ancestor(
                          of: find.text(label),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(deco.color, AppColors.chipBlue);
      expect(find.text(l10n.headerTitle(label)), findsOneWidget);
    }

    expectActive(l10n.navRating);
    expect(
      tester.getSize(find.byType(HeaderBar)).height,
      AppSizes.headerHeight,
    );
    expect(find.byType(StepStrip), findsOneWidget);
    expect(find.text(l10n.stepChip(1, l10n.stepFile)), findsOneWidget);
    expect(find.text(l10n.stepChip(2, l10n.stepCheck)), findsOneWidget);
    expect(find.text(l10n.stepChip(3, l10n.stepResult)), findsOneWidget);
    final chips = tester.widgetList<StepChip>(find.byType(StepChip));
    expect(chips.map((c) => c.status), [
      StepStatus.active,
      StepStatus.future,
      StepStatus.future,
    ]);

    await tester.tap(find.text(l10n.navHistory));
    await tester.pumpAndSettle();
    expectActive(l10n.navHistory);
    expect(find.byType(StepStrip), findsNothing);

    await tester.tap(find.text(l10n.navEmployees));
    await tester.pumpAndSettle();
    expectActive(l10n.navEmployees);
    expect(find.byType(StepStrip), findsNothing);
  });

  test('step chips follow the Rating state until S22D adds the stages', () {
    expect(stepStatusesFor(const RatingIdle()), [
      StepStatus.active,
      StepStatus.future,
      StepStatus.future,
    ]);
    expect(stepStatusesFor(const RatingChecking(fileName: 'f.xlsx')), [
      StepStatus.active,
      StepStatus.future,
      StepStatus.future,
    ]);
  });

  testWidgets('sidebar links take keyboard focus and open with Enter', (
    tester,
  ) async {
    await _pumpStartedApp(tester);
    final item = find.ancestor(
      of: find.text(l10n.navHistory),
      matching: find.byType(SidebarItem),
    );
    final focus = Focus.of(
      tester.element(
        find.descendant(of: item, matching: find.byType(Stack)).first,
      ),
    );
    focus.requestFocus();
    await tester.pump();
    expect(focus.hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(HistoryPage), findsOneWidget);

    final exit = Focus.of(tester.element(find.text(l10n.shellExit)));
    exit.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(find.text(l10n.shellExitLocked), findsOneWidget);
  });

  testWidgets('"Çıxış" only shows the locked toast', (tester) async {
    await _pumpStartedApp(tester);
    await tester.tap(find.text(l10n.shellExit));
    await tester.pump();
    expect(find.text(l10n.shellExitLocked), findsOneWidget);
    expect(find.byType(AppSidebar), findsOneWidget);
    await tester.pump(AppDurations.toastFade + AppDurations.toastStay);
    await tester.pumpAndSettle();
    expect(find.text(l10n.shellExitLocked), findsNothing);
  });

  testWidgets('destinations switch cleanly and the employees page reads the '
      'seeded roster through providers', (tester) async {
    await _pumpStartedApp(tester);

    await tester.tap(find.text(l10n.navEmployees));
    await tester.pumpAndSettle();
    expect(find.byType(EmployeesPage), findsOneWidget);
    expect(find.byType(RatingPage), findsNothing);
    expect(find.text(l10n.employeesActiveCount(12)), findsOneWidget);

    await tester.tap(find.text(l10n.navHistory));
    await tester.pumpAndSettle();
    expect(find.byType(HistoryPage), findsOneWidget);
    expect(find.text(l10n.historyPagePlaceholder), findsOneWidget);
    expect(find.byType(EmployeesPage), findsNothing);

    await tester.tap(find.text(l10n.navRating));
    await tester.pumpAndSettle();
    expect(find.byType(RatingPage), findsOneWidget);
    expect(find.text(l10n.ratingDropHint), findsOneWidget);
  });

  testWidgets('a release-style start shows an empty roster', (tester) async {
    await _pumpStartedApp(tester, seed: false);
    await tester.tap(find.text(l10n.navEmployees));
    await tester.pumpAndSettle();
    expect(find.text(l10n.employeesActiveCount(0)), findsOneWidget);
    expect(find.text(l10n.employeesEmpty), findsOneWidget);
  });

  testWidgets('ExportLabels come from the ARB file', (tester) async {
    await _pumpStartedApp(tester);
    final labels = _container(tester).read(exportLabelsProvider);

    expect(labels.ratingSheetName, l10n.exportRatingSheetName);
    expect(labels.checkSheetName, l10n.exportCheckSheetName);
    expect(labels.colRank, l10n.exportColRank);
    expect(labels.colEmployee, l10n.exportColEmployee);
    expect(labels.colSalesCount, l10n.exportColSalesCount);
    expect(labels.colAmount, l10n.exportColAmount);
    expect(labels.all, [
      l10n.exportRatingSheetName,
      l10n.exportCheckSheetName,
      l10n.exportTitle,
      l10n.exportDateLabel,
      l10n.exportColRank,
      l10n.exportColEmployee,
      l10n.exportColSalesCount,
      l10n.exportColAmount,
      l10n.exportTotalLabel,
      l10n.exportCheckMetricHeader,
      l10n.exportCheckValueHeader,
      l10n.exportCheckRunDate,
      l10n.exportCheckRunVersion,
      l10n.exportCheckRowsRead,
      l10n.exportCheckApproved,
      l10n.exportCheckExcludedStatus,
      l10n.exportCheckExcludedDate,
      l10n.exportCheckExcludedUser,
      l10n.exportCheckBlank,
      l10n.exportCheckRejected,
      l10n.exportCheckTotalRows,
      l10n.exportCheckGrandTotal,
      l10n.exportCheckUserExcludedAmount,
      l10n.exportCheckSourceSha256,
      l10n.exportCheckStatusBreakdown,
      l10n.exportCheckNotes,
      l10n.exportFileNamePrefix,
    ]);
  });

  testWidgets('providers wire the started database, settings and actor', (
    tester,
  ) async {
    final started = await _pumpStartedApp(tester);
    final c = _container(tester);

    expect(c.read(appDatabaseProvider), same(started.db));
    expect(c.read(appSettingsProvider).currencySymbol, '₼');
    expect(c.read(actorProvider).id, AppStartup.managerActor.id);
    expect(
      c.read(moneyFormatterProvider).format(Money.fromMinorUnits(125050)),
      startsWith('1'),
    );
    expect(c.read(rosterRepositoryProvider), isNotNull);
    expect(c.read(runRepositoryProvider), isNotNull);
    expect(c.read(profileRepositoryProvider), isNotNull);
    expect(c.read(settingsRepositoryProvider), isNotNull);
    expect(c.read(backupServiceProvider), isNotNull);
    expect(c.read(salesSourceProvider), isNotNull);
    expect(c.read(resultExporterProvider), isNotNull);
  });

  testWidgets('a startup failure shows the Azerbaijani error screen and never '
      'the shell', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          startupProvider.overrideWith(
            (ref) async => const Err(
              StartupFailure(
                code: StartupFailureCode.databaseCorrupt,
                detailCode: 'integrity_check_failed_1',
              ),
            ),
          ),
        ],
        child: const FinSoftRatingApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(l10n.startupErrorTitle), findsOneWidget);
    expect(find.text(l10n.startupFailureDatabaseCorrupt), findsOneWidget);
    expect(find.text(l10n.startupErrorHint), findsOneWidget);
    expect(
      find.text(l10n.errorCode('databaseCorrupt/integrity_check_failed_1')),
      findsOneWidget,
    );
    expect(find.byType(AppSidebar), findsNothing);
  });

  testWidgets('an exception thrown by startup also shows the error screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          startupProvider.overrideWith((ref) async => throw StateError('boom')),
        ],
        child: const FinSoftRatingApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(l10n.startupErrorTitle), findsOneWidget);
    expect(find.text(l10n.failureUnknown), findsOneWidget);
    expect(find.text(l10n.errorCode('StateError')), findsOneWidget);
    expect(find.byType(AppSidebar), findsNothing);
  });

  testWidgets('while starting, a loading view is shown', (tester) async {
    final never = Completer<Result<StartedApp, StartupFailure>>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [startupProvider.overrideWith((ref) => never.future)],
        child: const FinSoftRatingApp(),
      ),
    );
    await tester.pump();
    expect(find.text(l10n.startupLoading), findsOneWidget);
    expect(find.byType(AppSidebar), findsNothing);
  });

  testWidgets('an unexpected error shows a dismissible banner with its code '
      'only', (tester) async {
    await _pumpStartedApp(tester);
    _container(
      tester,
    ).read(unexpectedErrorProvider.notifier).report(StateError('Aysel 125,50'));
    await tester.pumpAndSettle();

    expect(find.text(l10n.unexpectedErrorTitle), findsOneWidget);
    expect(find.text(l10n.unexpectedErrorBody), findsOneWidget);
    expect(find.text(l10n.errorCode('StateError')), findsOneWidget);
    expect(find.textContaining('Aysel'), findsNothing);

    await tester.tap(find.text(l10n.actionClose));
    await tester.pumpAndSettle();
    expect(find.text(l10n.unexpectedErrorTitle), findsNothing);
  });

  testWidgets('a widget that fails to build shows the localized panel', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: appErrorWidgetBuilder(
          FlutterErrorDetails(exception: StateError('x')),
        ),
      ),
    );
    expect(find.text(l10n.unexpectedErrorPanel), findsOneWidget);
  });

  test('the global handlers route framework and platform errors to the '
      'reporter', () {
    final oldFlutter = FlutterError.onError;
    final oldPlatform = PlatformDispatcher.instance.onError;
    final oldBuilder = ErrorWidget.builder;
    addTearDown(() {
      FlutterError.onError = oldFlutter;
      PlatformDispatcher.instance.onError = oldPlatform;
      ErrorWidget.builder = oldBuilder;
    });
    final seen = <Object>[];
    installErrorHandlers((error, stack) => seen.add(error));

    FlutterError.onError!(FlutterErrorDetails(exception: StateError('a')));
    final handled = PlatformDispatcher.instance.onError!(
      ArgumentError('b'),
      StackTrace.empty,
    );

    expect(handled, isTrue);
    expect(seen, [isA<StateError>(), isA<ArgumentError>()]);
    expect(ErrorWidget.builder, appErrorWidgetBuilder);
  });

  test('the window opens at 1440 x 900 and never gets smaller than '
      '1000 x 650', () {
    expect(minWindowSize, const Size(1000, 650));
    expect(initialWindowSize, const Size(1440, 900));
  });

  test('the work day is shown as DD-MM-YYYY', () {
    expect(workDayText(DateTime(2026, 12, 2)), '02-12-2026');
    expect(workDayText(DateTime(2027, 1, 9)), '09-01-2027');
  });
}
