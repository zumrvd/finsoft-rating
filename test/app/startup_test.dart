import 'dart:io';

import 'package:drift/drift.dart' show Variable;
import 'package:finsoft_rating/app/startup.dart';
import 'package:finsoft_rating/application/ports/app_failure.dart';
import 'package:finsoft_rating/data/audit/audit_log_service.dart';
import 'package:finsoft_rating/data/clock/system_clock.dart';
import 'package:finsoft_rating/data/db/app_database.dart';
import 'package:finsoft_rating/data/repositories/drift_roster_repository.dart';
import 'package:finsoft_rating/data/seed/mock_roster_seed.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rating_core/rating_core.dart';

Directory _tempDir() {
  final dir = Directory.systemTemp.createTempSync('finsoft_startup_');
  addTearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });
  return dir;
}

Future<StartedApp> _start(String dataDir, {required bool seed}) async {
  final result = await AppStartup(dataDir: dataDir, seedMockRoster: seed).run();
  final started = switch (result) {
    Ok(:final value) => value,
    Err(:final error) => fail('startup failed: $error'),
  };
  return started;
}

Future<StartupFailure> _startFails(String dataDir) async {
  final result = await AppStartup(dataDir: dataDir, seedMockRoster: true).run();
  return switch (result) {
    Ok(:final value) => () async {
      await value.db.close();
      return fail('startup should fail');
    }(),
    Err(:final error) => error,
  };
}

Future<int> _count(AppDatabase db, String table) async {
  final row = await db
      .customSelect('SELECT COUNT(*) AS n FROM $table;')
      .getSingle();
  return row.read<int>('n');
}

void main() {
  test('the mock roster is the 12 fictional blueprint employees', () {
    expect(mockRosterNames, hasLength(12));
    expect(mockRosterNames.toSet(), hasLength(12));
    expect(mockRosterNames, contains('aysel. mammadova'));
    expect(mockRosterNames, contains('orkhan. hasanov'));
  });

  test('debug seed inserts the 12 mock employees and the default profile, '
      'with audit entries', () async {
    final dir = _tempDir();
    final started = await _start(dir.path, seed: true);
    addTearDown(started.db.close);

    final names = (await started.db.select(started.db.employees).get())
        .map((e) => e.fullName)
        .toSet();
    expect(names, mockRosterNames.toSet());
    expect(await _count(started.db, 'parser_profiles'), 1);
    expect(started.activeProfile.isActive, isTrue);
    final seeded = await started.db
        .customSelect(
          'SELECT COUNT(*) AS n FROM audit_log WHERE action_code = ?;',
          variables: [Variable.withString('employee_created')],
        )
        .getSingle();
    expect(seeded.read<int>('n'), 12);
    expect(File(p.join(dir.path, AppStartup.dbFileName)).existsSync(), isTrue);
  });

  test('release behaviour: no seed leaves the roster empty but still '
      'creates the default profile', () async {
    final dir = _tempDir();
    final started = await _start(dir.path, seed: false);
    addTearDown(started.db.close);

    expect(await _count(started.db, 'employees'), 0);
    expect(await _count(started.db, 'parser_profiles'), 1);
  });

  test('the seed runs once: a second start does not duplicate', () async {
    final dir = _tempDir();
    final first = await _start(dir.path, seed: true);
    await first.db.close();
    final second = await _start(dir.path, seed: true);
    addTearDown(second.db.close);

    expect(await _count(second.db, 'employees'), 12);
    expect(await _count(second.db, 'parser_profiles'), 1);
  });

  test('a release start followed by a debug start still seeds an empty '
      'roster, but never a non-empty one', () async {
    final dir = _tempDir();
    final release = await _start(dir.path, seed: false);
    await release.db.close();
    final debug = await _start(dir.path, seed: true);
    expect(await _count(debug.db, 'employees'), 12);
    await debug.db.close();

    final other = _tempDir();
    final empty = await _start(other.path, seed: false);
    final created = await DriftRosterRepository(
      empty.db,
      AuditLogService(empty.db),
      const SystemClock(),
    ).createEmployee(fullName: 'test. ishchi', actor: AppStartup.systemActor);
    expect(created, isA<Ok<Employee, AppFailure>>());
    await empty.db.close();
    final notSeeded = await _start(other.path, seed: true);
    addTearDown(notSeeded.db.close);
    expect(await _count(notSeeded.db, 'employees'), 1);
  });

  test('settings load at startup with defaults', () async {
    final dir = _tempDir();
    final started = await _start(dir.path, seed: false);
    addTearDown(started.db.close);
    expect(started.settings.currencySymbol, '₼');
  });

  test('a data folder that cannot be created fails closed', () async {
    final dir = _tempDir();
    final blocker = File(p.join(dir.path, 'blocker'))..writeAsStringSync('x');
    final failure = await _startFails(p.join(blocker.path, 'data'));
    expect(failure.code, StartupFailureCode.dataFolderUnavailable);
  });

  test('a file that is not a database fails closed as corrupt', () async {
    final dir = _tempDir();
    File(
      p.join(dir.path, AppStartup.dbFileName),
    ).writeAsStringSync('this is not a sqlite database at all' * 200);
    final failure = await _startFails(dir.path);
    expect(failure.code, StartupFailureCode.databaseCorrupt);
  });

  test('a removed trigger fails closed', () async {
    final dir = _tempDir();
    final started = await _start(dir.path, seed: false);
    await started.db.customStatement('DROP TRIGGER trg_audit_log_no_delete;');
    await started.db.close();

    final failure = await _startFails(dir.path);
    expect(failure.code, StartupFailureCode.triggersInvalid);
    expect(failure.detailCode, contains('trg_audit_log_no_delete'));
  });

  test(
    'a truncated audit chain fails closed even with triggers restored',
    () async {
      final dir = _tempDir();
      final started = await _start(dir.path, seed: true);
      final db = started.db;
      final ddl = await db
          .customSelect(
            "SELECT sql FROM sqlite_master WHERE name = 'trg_audit_log_no_delete';",
          )
          .getSingle();
      await db.customStatement('DROP TRIGGER trg_audit_log_no_delete;');
      await db.customStatement(
        'DELETE FROM audit_log WHERE seq = (SELECT MAX(seq) FROM audit_log);',
      );
      await db.customStatement('${ddl.read<String>('sql')};');
      expect((await AuditLogService(db).verifyChain()).isValid, isFalse);
      await db.close();

      final failure = await _startFails(dir.path);
      expect(failure.code, StartupFailureCode.auditChainBroken);
    },
  );

  test('the data folder must be the FinSoftRating folder under the local '
      'application data folder', () async {
    final dir = _tempDir();
    final good = Directory(p.join(dir.path, 'FinSoftRating'));
    final ok = await resolveDataDir(localAppDir: () async => good);
    expect(ok, isA<Ok<String, StartupFailure>>());
    expect((ok as Ok<String, StartupFailure>).value, good.path);
    expect(good.existsSync(), isTrue);

    final wrong = await resolveDataDir(
      localAppDir: () async => Directory(p.join(dir.path, 'com.example')),
    );
    expect(
      (wrong as Err<String, StartupFailure>).error.code,
      StartupFailureCode.dataFolderUnavailable,
    );

    final throws = await resolveDataDir(
      localAppDir: () async => throw const FileSystemException('denied'),
    );
    expect(
      (throws as Err<String, StartupFailure>).error.code,
      StartupFailureCode.dataFolderUnavailable,
    );
  });
}
