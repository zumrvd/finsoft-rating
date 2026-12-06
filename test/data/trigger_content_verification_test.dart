import 'dart:io';

import 'package:finsoft_rating/data/db/app_database.dart';
import 'package:finsoft_rating/data/db/db_failure.dart';
import 'package:finsoft_rating/data/db/triggers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

/// S14B B3: triggers and the partial unique index are verified by content,
/// not only by name.
void main() {
  Matcher failsWith(String detailCode) => throwsA(
    isA<DbFailure>().having((f) => f.detailCode, 'detailCode', detailCode),
  );

  test('a freshly created database passes verification', () async {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    await db.customSelect('SELECT 1;').get();
    await DbTriggers.verifyInstalled(db);
  });

  test('a renamed-but-gutted trigger fails verification', () async {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    await db.customSelect('SELECT 1;').get();
    await db.customStatement('DROP TRIGGER trg_run_rows_final_no_update;');
    await db.customStatement(
      'CREATE TRIGGER trg_run_rows_final_no_update BEFORE UPDATE ON run_rows '
      'WHEN 0 BEGIN SELECT 1; END;',
    );
    await expectLater(
      DbTriggers.verifyInstalled(db),
      failsWith('altered_trigger_trg_run_rows_final_no_update'),
    );
  });

  test(
    'a missing or altered partial unique index fails verification',
    () async {
      final db = AppDatabase.inMemory();
      addTearDown(db.close);
      await db.customSelect('SELECT 1;').get();
      await db.customStatement('DROP INDEX idx_employees_active_name_key;');
      await expectLater(
        DbTriggers.verifyInstalled(db),
        failsWith('missing_index_idx_employees_active_name_key'),
      );
      await db.customStatement(
        'CREATE INDEX idx_employees_active_name_key ON employees(name_key);',
      );
      await expectLater(
        DbTriggers.verifyInstalled(db),
        failsWith('altered_index_idx_employees_active_name_key'),
      );
    },
  );

  test('a missing or altered external-ID index fails verification', () async {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    await db.customSelect('SELECT 1;').get();
    await db.customStatement('DROP INDEX idx_employees_active_external_id;');
    await expectLater(
      DbTriggers.verifyInstalled(db),
      failsWith('missing_index_idx_employees_active_external_id'),
    );
    await db.customStatement(
      'CREATE UNIQUE INDEX idx_employees_active_external_id '
      'ON employees(external_id);',
    );
    await expectLater(
      DbTriggers.verifyInstalled(db),
      failsWith('altered_index_idx_employees_active_external_id'),
    );
  });

  // S15 objects: each one must be checked on open.
  for (final (kind, name) in [
    ('INDEX', 'idx_runs_date_version_live'),
    ('INDEX', 'idx_runs_one_draft_per_date'),
    ('INDEX', 'idx_parser_profiles_version_no'),
    ('INDEX', 'idx_parser_profiles_one_active'),
    ('TRIGGER', 'trg_parser_profiles_no_content_update'),
    ('TRIGGER', 'trg_parser_profiles_no_delete'),
  ]) {
    test('dropping $name fails verification', () async {
      final db = AppDatabase.inMemory();
      addTearDown(db.close);
      await db.customSelect('SELECT 1;').get();
      await db.customStatement('DROP $kind $name;');
      await expectLater(
        DbTriggers.verifyInstalled(db),
        failsWith('missing_${kind.toLowerCase()}_$name'),
      );
    });
  }

  test('whitespace differences alone do not fail verification', () async {
    expect(
      DbTriggers.normalizeSql('CREATE  TRIGGER\n  t\tBEGIN  END ;'),
      DbTriggers.normalizeSql('CREATE TRIGGER t BEGIN END;'),
    );
  });

  test('reopening a tampered file database fails closed', () async {
    final dir = Directory.systemTemp.createTempSync('finsoft_b3_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File(p.join(dir.path, 'b3.db'));

    final db = AppDatabase.openFile(file);
    await db.customSelect('SELECT 1;').get();
    await db.close();

    final raw = sqlite3.open(file.path);
    raw.execute('DROP TRIGGER trg_audit_log_no_delete;');
    raw.execute(
      'CREATE TRIGGER trg_audit_log_no_delete BEFORE DELETE ON audit_log '
      'WHEN 0 BEGIN SELECT 1; END;',
    );
    raw.close();

    final reopened = AppDatabase.openFile(file);
    addTearDown(reopened.close);
    await expectLater(
      reopened.customSelect('SELECT 1;').get(),
      failsWith('altered_trigger_trg_audit_log_no_delete'),
    );
  });
}
