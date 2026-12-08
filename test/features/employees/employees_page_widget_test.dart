import 'dart:io';

import 'package:finsoft_rating/app/app.dart';
import 'package:finsoft_rating/app/providers.dart';
import 'package:finsoft_rating/app/startup.dart';
import 'package:finsoft_rating/application/ports/actor.dart';
import 'package:finsoft_rating/application/ports/app_failure.dart';
import 'package:finsoft_rating/data/audit/audit_log_service.dart';
import 'package:finsoft_rating/data/clock/system_clock.dart';
import 'package:finsoft_rating/data/repositories/drift_roster_repository.dart';
import 'package:finsoft_rating/features/employees/employees_page.dart';
import 'package:finsoft_rating/l10n/app_localizations.dart';
import 'package:finsoft_rating/widgets/app_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';

final AppLocalizations l10n = lookupAppLocalizations(appLocale);

/// Starts the real app (debug seed: the 12 fictional employees), with one
/// employee deactivated, and opens İşçilər.
Future<void> _open(WidgetTester tester) async {
  final started = await tester.runAsync(() async {
    final dir = Directory.systemTemp.createTempSync('finsoft_staff_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final app =
        (await AppStartup(dataDir: dir.path, seedMockRoster: true).run()
                as Ok<StartedApp, StartupFailure>)
            .value;
    final roster = DriftRosterRepository(
      app.db,
      AuditLogService(app.db),
      const SystemClock(),
    );
    final all =
        (await roster.listEmployees() as Ok<List<Employee>, AppFailure>).value;
    final ulvi = all.firstWhere((e) => e.fullName == 'ulvi. jafarov');
    await roster.setEmployeeActive(
      employeeId: ulvi.id,
      isActive: false,
      actor: const Actor(id: 'test', role: 'manager'),
    );
    return app;
  });
  addTearDown(() => tester.runAsync(started!.db.close));
  await tester.binding.setSurfaceSize(initialWindowSize);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [startupProvider.overrideWith((ref) async => Ok(started!))],
      child: const FinSoftRatingApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(l10n.navEmployees));
  await tester.pumpAndSettle();
}

List<String> _cells(WidgetTester tester, int column) {
  final texts = <String>[];
  for (var i = 0; i < 20; i++) {
    final row = find.byKey(ValueKey('grid-row-$i'));
    if (row.evaluate().isEmpty) continue;
    final cells = find.descendant(of: row, matching: find.byType(Text));
    texts.add(tester.widget<Text>(cells.at(column)).data!);
  }
  return texts;
}

Future<void> _search(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(EmployeesPage.searchKey), text);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the list shows the active employees in Azerbaijani order, '
      'numbered, with the guide\'s header, info line and count', (
    tester,
  ) async {
    await _open(tester);
    expect(find.text(l10n.employeesActiveCount(11)), findsOneWidget);
    expect(find.text(l10n.employeesInfo), findsOneWidget);
    expect(find.text(l10n.employeesSearchHint), findsOneWidget);
    for (final h in [
      l10n.employeesColNumber,
      l10n.employeesColName,
      l10n.employeesColStatus,
    ]) {
      expect(find.text(h), findsOneWidget);
    }
    final names = _cells(tester, 1);
    expect(names, hasLength(11));
    expect(names, isNot(contains('ulvi. jafarov')), reason: 'inactive');
    expect(names.first, 'aysel. mammadova');
    final sorted = [...names]..sort(AzerbaijaniCollation.compare);
    expect(names, sorted);
    expect(_cells(tester, 0), [for (var i = 1; i <= 11; i++) '$i']);
    // Name in bold, status as the ok pill "Aktiv".
    final first = find.descendant(
      of: find.byKey(const ValueKey('grid-row-0')),
      matching: find.text('aysel. mammadova'),
    );
    expect(tester.widget<Text>(first).style!.fontWeight, FontWeight.bold);
    expect(
      find.widgetWithText(AppPill, l10n.employeesStatusActive),
      findsNWidgets(11),
    );
    final pill = tester.widget<AppPill>(find.byType(AppPill).first);
    expect(pill.variant, AppPillVariant.ok);
  });

  testWidgets('search is case-insensitive, renumbers the rows and shows '
      '"Nəticə tapılmadı" when nothing matches', (tester) async {
    await _open(tester);
    await _search(tester, 'HASANOV');
    expect(_cells(tester, 1), ['orkhan. hasanov']);
    expect(_cells(tester, 0), ['1']);
    expect(find.text(l10n.employeesActiveCount(11)), findsOneWidget);

    await _search(tester, 'İLKİN');
    expect(_cells(tester, 1), ['ilkin. rzayev']);

    await _search(tester, 'zzz');
    expect(_cells(tester, 1), isEmpty);
    expect(find.text(l10n.gridNoResults), findsOneWidget);

    await _search(tester, '');
    expect(_cells(tester, 1), hasLength(11));
  });

  testWidgets('the page has no add, edit, deactivate or import control '
      '(A-019)', (tester) async {
    await _open(tester);
    final page = find.byType(EmployeesPage);
    for (final type in [
      ElevatedButton,
      FilledButton,
      OutlinedButton,
      TextButton,
      IconButton,
      Checkbox,
      Switch,
      PopupMenuButton,
    ]) {
      expect(
        find.descendant(of: page, matching: find.byType(type)),
        findsNothing,
        reason: '$type',
      );
    }
    // The only input is the search field.
    expect(
      find.descendant(of: page, matching: find.byType(TextField)),
      findsOneWidget,
    );
    // Tapping a row only selects it.
    await tester.tap(find.byKey(const ValueKey('grid-row-0')));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
  });
}
