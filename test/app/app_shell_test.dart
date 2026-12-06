import 'dart:async';
import 'dart:io';
import 'dart:ui' show PlatformDispatcher;

import 'package:finsoft_rating/app/app.dart';
import 'package:finsoft_rating/app/error_boundary.dart';
import 'package:finsoft_rating/app/providers.dart';
import 'package:finsoft_rating/app/startup.dart';
import 'package:finsoft_rating/app/theme.dart';
import 'package:finsoft_rating/features/employees/employees_page.dart';
import 'package:finsoft_rating/features/history/history_page.dart';
import 'package:finsoft_rating/features/rating/rating_page.dart';
import 'package:finsoft_rating/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
  await tester.pumpWidget(
    ProviderScope(
      overrides: [startupProvider.overrideWith((ref) async => Ok(started!))],
      child: const FinSoftRatingApp(),
    ),
  );
  await tester.pumpAndSettle();
  return started!;
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  testWidgets('the shell shows three destinations and the gear, all from '
      'the ARB file', (tester) async {
    await _pumpStartedApp(tester);

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text(l10n.navRating), findsOneWidget);
    expect(find.text(l10n.navEmployees), findsOneWidget);
    expect(find.text(l10n.navHistory), findsOneWidget);
    expect(find.byTooltip(l10n.settingsTitle), findsOneWidget);
    expect(find.byType(RatingPage), findsOneWidget);
    expect(find.text(l10n.ratingPageTitle), findsOneWidget);
    expect(tester.widget<Title>(find.byType(Title)).title, l10n.appTitle);
  });

  testWidgets('destinations switch cleanly and the employees page reads the '
      'seeded roster through providers', (tester) async {
    await _pumpStartedApp(tester);

    await tester.tap(find.text(l10n.navEmployees));
    await tester.pumpAndSettle();
    expect(find.byType(EmployeesPage), findsOneWidget);
    expect(find.byType(RatingPage), findsNothing);
    expect(find.text(l10n.employeesCount(12)), findsOneWidget);

    await tester.tap(find.text(l10n.navHistory));
    await tester.pumpAndSettle();
    expect(find.byType(HistoryPage), findsOneWidget);
    expect(find.text(l10n.historyPagePlaceholder), findsOneWidget);
    expect(find.byType(EmployeesPage), findsNothing);

    await tester.tap(find.text(l10n.navRating));
    await tester.pumpAndSettle();
    expect(find.byType(RatingPage), findsOneWidget);
    expect(find.text(l10n.ratingPagePlaceholder), findsOneWidget);
  });

  testWidgets('a release-style start shows an empty roster', (tester) async {
    await _pumpStartedApp(tester, seed: false);
    await tester.tap(find.text(l10n.navEmployees));
    await tester.pumpAndSettle();
    expect(find.text(l10n.employeesCount(0)), findsOneWidget);
  });

  testWidgets('the gear opens the settings placeholder dialog', (tester) async {
    await _pumpStartedApp(tester);

    await tester.tap(find.byTooltip(l10n.settingsTitle));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(l10n.settingsPlaceholder), findsOneWidget);

    await tester.tap(find.text(l10n.actionClose));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('the theme is Material 3 with text of at least 14 points', (
    tester,
  ) async {
    await _pumpStartedApp(tester);
    final theme = Theme.of(tester.element(find.byType(RatingPage)));

    expect(theme.useMaterial3, isTrue);
    final t = theme.textTheme;
    final styles = <String, TextStyle?>{
      'displayLarge': t.displayLarge,
      'displayMedium': t.displayMedium,
      'displaySmall': t.displaySmall,
      'headlineLarge': t.headlineLarge,
      'headlineMedium': t.headlineMedium,
      'headlineSmall': t.headlineSmall,
      'titleLarge': t.titleLarge,
      'titleMedium': t.titleMedium,
      'titleSmall': t.titleSmall,
      'bodyLarge': t.bodyLarge,
      'bodyMedium': t.bodyMedium,
      'bodySmall': t.bodySmall,
      'labelLarge': t.labelLarge,
      'labelMedium': t.labelMedium,
      'labelSmall': t.labelSmall,
    };
    for (final MapEntry(:key, :value) in styles.entries) {
      expect(value?.fontSize, isNotNull, reason: key);
      expect(value!.fontSize, greaterThanOrEqualTo(14), reason: key);
    }
    final base = DefaultTextStyle.of(
      tester.element(find.text(l10n.ratingPagePlaceholder)),
    ).style;
    expect(base.fontSize, greaterThanOrEqualTo(14));
  });

  test('theme colours are high contrast and every severity has an icon, '
      'a colour and an ARB label', () {
    final theme = buildAppTheme();
    final s = theme.colorScheme;
    expect(_contrast(s.onSurface, s.surface), greaterThanOrEqualTo(7));
    expect(_contrast(s.onPrimary, s.primary), greaterThanOrEqualTo(4.5));
    expect(_contrast(s.onError, s.error), greaterThanOrEqualTo(4.5));

    final tokens = theme.extension<SeverityTokens>();
    expect(tokens, isNotNull);
    final icons = <IconData>{};
    for (final severity in IssueSeverity.values) {
      final token = tokens!.of(severity);
      icons.add(token.icon);
      expect(
        _contrast(token.foreground, token.background),
        greaterThanOrEqualTo(4.5),
        reason: severity.name,
      );
    }
    expect(icons, hasLength(IssueSeverity.values.length));
    expect(severityLabel(l10n, IssueSeverity.blocking), l10n.severityBlocking);
    expect(
      severityLabel(l10n, IssueSeverity.needsConfirmation),
      l10n.severityNeedsConfirmation,
    );
    expect(severityLabel(l10n, IssueSeverity.info), l10n.severityInfo);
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
    expect(find.byType(NavigationRail), findsNothing);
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
    expect(find.byType(NavigationRail), findsNothing);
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
    expect(find.byType(NavigationRail), findsNothing);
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

  test('the minimum window size is 1000 x 650', () {
    expect(minWindowSize, const Size(1000, 650));
  });
}
