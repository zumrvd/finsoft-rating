import 'dart:io';

import 'package:finsoft_rating/app/app.dart';
import 'package:finsoft_rating/app/providers.dart';
import 'package:finsoft_rating/app/startup.dart';
import 'package:finsoft_rating/application/services/startup_recovery_service.dart';
import 'package:finsoft_rating/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';

final AppLocalizations l10n = lookupAppLocalizations(appLocale);

Future<void> _pump(WidgetTester tester, RecoveryReport report) async {
  final real = await tester.runAsync(() async {
    final dir = Directory.systemTemp.createTempSync('finsoft_notice_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final result = await AppStartup(
      dataDir: dir.path,
      seedMockRoster: true,
    ).run();
    return (result as Ok<StartedApp, StartupFailure>).value;
  });
  addTearDown(() => tester.runAsync(real!.db.close));
  final started = StartedApp(
    db: real!.db,
    dataDir: real.dataDir,
    settings: real.settings,
    activeProfile: real.activeProfile,
    folders: real.folders,
    recovery: report,
  );
  await tester.binding.setSurfaceSize(initialWindowSize);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [startupProvider.overrideWith((ref) async => Ok(started))],
      child: const FinSoftRatingApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('after an interrupted session the notice lists the closed '
      'dates and the deleted and kept files once', (tester) async {
    await _pump(
      tester,
      RecoveryReport(
        quarantinedDates: [LocalDate(2026, 12, 2)],
        removedFiles: const ['Reytinq_2026-12-02.xlsx'],
        keptFiles: const ['Dekabr.xlsx'],
      ),
    );
    expect(find.text(l10n.recoveryTitle), findsOneWidget);
    final body = [
      l10n.recoveryBody('2026-12-02'),
      l10n.recoveryRemoved('Reytinq_2026-12-02.xlsx'),
      l10n.recoveryKept('Dekabr.xlsx'),
    ].join('\n');
    expect(find.text(body), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('recovery-ok')));
    await tester.pumpAndSettle();
    expect(find.text(l10n.recoveryTitle), findsNothing);
  });

  testWidgets('a clean start shows no notice', (tester) async {
    await _pump(tester, const RecoveryReport(removedTemps: 2));
    expect(find.text(l10n.recoveryTitle), findsNothing);
  });

  testWidgets('a recovery that could not finish says so', (tester) async {
    await _pump(
      tester,
      const RecoveryReport(
        failure: StartupFailure(code: StartupFailureCode.databaseOpenFailed),
      ),
    );
    expect(find.text(l10n.recoveryFailed), findsOneWidget);
  });
}
