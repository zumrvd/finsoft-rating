import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull;
import 'package:finsoft_rating/data/db/app_database.dart';
import 'package:finsoft_rating/data/db/db_pragmas.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

void main() {
  group('AppDatabase engine & PRAGMAs', () {
    test(
      'in-memory DB enables foreign_keys=1, synchronous=2 (FULL), and enforces FK',
      () async {
        final db = AppDatabase.inMemory(
          nowUtc: () => DateTime.utc(2026, 12, 5, 10, 0),
        );
        addTearDown(db.close);

        expect(db.schemaVersion, 1);

        final fkRows = await db.customSelect('PRAGMA foreign_keys;').get();
        expect(fkRows.single.read<int>('foreign_keys'), 1);

        final syncRows = await db.customSelect('PRAGMA synchronous;').get();
        expect(syncRows.single.read<int>('synchronous'), 2);

        final journalRows = await db.customSelect('PRAGMA journal_mode;').get();
        expect(journalRows.single.read<String>('journal_mode'), 'memory');

        await db.customStatement(
          'CREATE TABLE parent_tmp (id INTEGER PRIMARY KEY) STRICT;',
        );
        await db.customStatement(
          'CREATE TABLE child_tmp ('
          '  id INTEGER PRIMARY KEY, '
          '  parent_id INTEGER NOT NULL REFERENCES parent_tmp(id)'
          ') STRICT;',
        );

        await expectLater(
          db.customStatement(
            'INSERT INTO child_tmp (id, parent_id) VALUES (1, 999);',
          ),
          throwsA(isA<SqliteException>()),
        );

        await db.customStatement('INSERT INTO parent_tmp (id) VALUES (10);');
        await db.customStatement(
          'INSERT INTO child_tmp (id, parent_id) VALUES (1, 10);',
        );
        final children = await db
            .customSelect('SELECT * FROM child_tmp;')
            .get();
        expect(children.length, 1);
      },
    );

    test(
      'app_meta enforces STRICT typing and single-row CHECK (id = 1)',
      () async {
        final db = AppDatabase.inMemory(
          appVersion: '1.0.0+1',
          nowUtc: () => DateTime.utc(2026, 12, 5, 12, 30),
        );
        addTearDown(db.close);

        final metaRows = await db.select(db.appMeta).get();
        expect(metaRows.length, 1);
        expect(metaRows.single.id, 1);
        expect(metaRows.single.schemaVersion, 1);
        expect(metaRows.single.appVersion, '1.0.0+1');
        expect(metaRows.single.createdAt, '2026-12-05T12:30:00.000Z');

        // Single-row CHECK (id = 1) must reject id = 2.
        await expectLater(
          db
              .into(db.appMeta)
              .insert(
                AppMetaCompanion.insert(
                  id: const Value(2),
                  schemaVersion: 1,
                  appVersion: '1.0.0+1',
                  createdAt: '2026-12-05T12:30:00.000Z',
                ),
              ),
          throwsA(isA<SqliteException>()),
        );

        // STRICT typing must reject TEXT in INTEGER column schema_version.
        await expectLater(
          db.customStatement(
            "INSERT OR REPLACE INTO app_meta (id, schema_version, app_version, created_at) "
            "VALUES (1, 'not-an-int', '1.0.0+1', '2026-12-05T12:30:00.000Z');",
          ),
          throwsA(isA<SqliteException>()),
        );
      },
    );

    test(
      'file-backed temp DB opens without a key, uses WAL, and is plain SQLite '
      '(A-002: no SQLCipher)',
      () async {
        final tempDir = Directory.systemTemp.createTempSync('finsoft_db_test_');
        addTearDown(() {
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });

        final dbFile = File(p.join(tempDir.path, 'rating_test.db'));

        final db = AppDatabase.openFile(
          dbFile,
          appVersion: '1.0.0+1',
          nowUtc: () => DateTime.utc(2026, 12, 5, 14, 0),
        );
        try {
          final meta = await db.select(db.appMeta).getSingle();
          expect(meta.id, 1);
          expect(meta.schemaVersion, 1);

          final journalRows = await db
              .customSelect('PRAGMA journal_mode;')
              .get();
          expect(journalRows.single.read<String>('journal_mode'), 'wal');

          // Plain SQLite ignores the unknown pragma and returns no row;
          // SQLCipher would return its version.
          final cipherRows = await db
              .customSelect('PRAGMA cipher_version;')
              .get();
          expect(cipherRows, isEmpty);

          final versionRows = await db
              .customSelect('SELECT sqlite_version() AS v;')
              .get();
          final version = versionRows.single.read<String>('v');
          expect(DbPragmas.isSqliteVersionAtLeast(version, 3, 37), isTrue);
        } finally {
          await db.close();
        }

        // Reopening the same file needs no key and preserves data.
        final reopenedDb = AppDatabase.openFile(dbFile);
        try {
          final meta = await reopenedDb.select(reopenedDb.appMeta).getSingle();
          expect(meta.appVersion, '1.0.0+1');
        } finally {
          await reopenedDb.close();
        }

        // The file starts with the plain SQLite header (not encrypted).
        final header = dbFile.readAsBytesSync().take(15).toList();
        expect(String.fromCharCodes(header), 'SQLite format 3');
      },
    );

    test('DbPragmas.isSqliteVersionAtLeast checks 3.37+ correctly', () {
      expect(DbPragmas.isSqliteVersionAtLeast('3.37.0', 3, 37), isTrue);
      expect(DbPragmas.isSqliteVersionAtLeast('3.45.3', 3, 37), isTrue);
      expect(DbPragmas.isSqliteVersionAtLeast('4.0.0', 3, 37), isTrue);
      expect(DbPragmas.isSqliteVersionAtLeast('3.36.9', 3, 37), isFalse);
      expect(DbPragmas.isSqliteVersionAtLeast('2.99.0', 3, 37), isFalse);
      expect(DbPragmas.isSqliteVersionAtLeast('bad', 3, 37), isFalse);
    });
  });
}
