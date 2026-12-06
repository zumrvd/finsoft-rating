import 'dart:io';

import 'package:drift/drift.dart' show Migrator;
import 'package:drift/native.dart';
import 'package:finsoft_rating/data/db/app_database.dart';
import 'package:finsoft_rating/data/db/db_failure.dart';
import 'package:finsoft_rating/data/db/triggers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

/// Expected shape of each released schema version. A future v2 adds an
/// entry here plus a v1 -> v2 upgrade test that opens a v1 fixture file.
const Map<int, List<String>> schemaTablesByVersion = {
  1: [
    'app_meta',
    'audit_log',
    'employee_aliases',
    'employees',
    'parser_profiles',
    'run_issues',
    'run_rows',
    'runs',
    'settings',
  ],
};

void main() {
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('finsoft_s16_mig_');
    file = File(p.join(dir.path, 'schema.db'));
  });
  tearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  Future<void> openAndClose() async {
    final db = AppDatabase.openFile(
      file,
      nowUtc: () => DateTime.utc(2026, 12, 6, 9),
    );
    try {
      await db.customSelect('SELECT 1').get();
    } finally {
      await db.close();
    }
  }

  test('the current schema version has a fixture entry', () {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    expect(schemaTablesByVersion.keys, contains(db.schemaVersion));
    expect(
      schemaTablesByVersion.keys.reduce((a, b) => a > b ? a : b),
      db.schemaVersion,
    );
  });

  test('a new v1 file has user_version 1, the v1 tables, all STRICT', () async {
    await openAndClose();

    final raw = sqlite3.open(file.path, mode: OpenMode.readOnly);
    try {
      expect(raw.select('PRAGMA user_version').single.values.single, 1);
      final tables = raw.select(
        "SELECT name, strict FROM pragma_table_list "
        "WHERE schema = 'main' AND type = 'table' "
        "AND name NOT LIKE 'sqlite_%' ORDER BY name",
      );
      expect(tables.map((r) => r['name']), schemaTablesByVersion[1]);
      expect(tables.map((r) => r['strict']), everyElement(1));
    } finally {
      raw.close();
    }
  });

  test(
    'reopening runs beforeOpen again without duplicating anything',
    () async {
      await openAndClose();
      String snapshot() {
        final raw = sqlite3.open(file.path, mode: OpenMode.readOnly);
        try {
          final objects = raw
              .select(
                "SELECT type, name, sql FROM sqlite_master ORDER BY type, name",
              )
              .map((r) => '${r['type']}|${r['name']}|${r['sql']}')
              .join('\n');
          final meta = raw.select('SELECT * FROM app_meta').toList();
          return '$objects\n$meta';
        } finally {
          raw.close();
        }
      }

      final first = snapshot();
      await openAndClose();
      await openAndClose();

      expect(snapshot(), first);
      final raw = sqlite3.open(file.path, mode: OpenMode.readOnly);
      try {
        expect(raw.select('SELECT COUNT(*) AS c FROM app_meta').single['c'], 1);
        final triggers = raw
            .select("SELECT name FROM sqlite_master WHERE type = 'trigger'")
            .map((r) => r['name'] as String);
        expect(triggers.toSet(), DbTriggers.requiredTriggerNames.toSet());
      } finally {
        raw.close();
      }
    },
  );

  test(
    'a file from a newer schema version is refused (no downgrade)',
    () async {
      await openAndClose();
      final raw = sqlite3.open(file.path);
      raw
        ..execute('PRAGMA user_version = 2;')
        ..close();

      final db = AppDatabase.openFile(file);
      addTearDown(db.close);
      await expectLater(
        db.customSelect('SELECT 1').get(),
        throwsA(
          isA<DbFailure>().having(
            (f) => f.code,
            'code',
            DbFailureCode.migrationFailed,
          ),
        ),
      );
    },
  );

  test(
    'S16A G3: a corrupt file is refused before any migration step runs',
    () async {
      await openAndClose();
      _corruptPagesAfterHeader(file.path);

      final db = _UpgradeProbe(NativeDatabase(file));
      addTearDown(db.close);
      await expectLater(
        db.customSelect('SELECT 1').get(),
        throwsA(
          isA<DbFailure>().having(
            (f) => f.code,
            'code',
            DbFailureCode.corruptDatabase,
          ),
        ),
      );
      expect(db.migrationStepsRan, isFalse);
    },
  );
}

/// Pretends to be schema v2 so Drift calls `onUpgrade(1, 2)` on a v1 file.
final class _UpgradeProbe extends AppDatabase {
  _UpgradeProbe(super.executor);

  bool migrationStepsRan = false;

  @override
  int get schemaVersion => 2;

  @override
  Future<void> migrateSchema(Migrator m, int from, int to) async {
    migrationStepsRan = true;
  }
}

/// Overwrites the start of every page after the header page; page 1 stays
/// intact so `user_version` is still readable and Drift starts an upgrade.
void _corruptPagesAfterHeader(String path) {
  final raf = File(path).openSync(mode: FileMode.append);
  try {
    final length = raf.lengthSync();
    const pageSize = 4096;
    for (var offset = pageSize; offset < length; offset += pageSize) {
      raf
        ..setPositionSync(offset)
        ..writeFromSync(List<int>.filled(64, 0xFF));
    }
  } finally {
    raf.closeSync();
  }
}
