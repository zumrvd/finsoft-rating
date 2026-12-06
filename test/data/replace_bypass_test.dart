import 'package:finsoft_rating/data/db/app_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

/// S16A G1: `INSERT OR REPLACE` deletes the conflicting row. Without
/// `recursive_triggers = ON` that implicit delete skips the BEFORE DELETE
/// guards, so locked rows could be swapped silently.
void main() {
  const nowIso = '2026-12-06T10:00:00.000Z';
  late AppDatabase db;

  Future<void> insertRun(String id, String date, String status) =>
      db.customStatement(
        'INSERT INTO runs (id, run_date, version_no, status, source_sha256, '
        'parser_profile_id, grand_total_minor, rows_read, rows_approved, '
        "created_at) VALUES ('$id', '$date', 1, '$status', '${'a' * 64}', "
        "'prof-1', 0, 0, 0, '$nowIso');",
      );

  Future<String> replaceRun(String id, String date) async {
    await db.customStatement(
      'INSERT OR REPLACE INTO runs (id, run_date, version_no, status, '
      'source_sha256, parser_profile_id, grand_total_minor, rows_read, '
      "rows_approved, created_at) VALUES ('$id', '$date', 1, 'draft', "
      "'${'b' * 64}', 'prof-1', 0, 0, 0, '$nowIso');",
    );
    return 'replaced';
  }

  setUp(() async {
    db = AppDatabase.inMemory();
    await db
        .into(db.parserProfiles)
        .insert(
          ParserProfilesCompanion.insert(
            id: 'prof-1',
            versionNo: 1,
            name: 'Mock',
            configJson: '{"v":1}',
            isActive: 1,
            createdAt: nowIso,
          ),
        );
  });
  tearDown(() => db.close());

  Future<String> runStatus(String id) async =>
      (await db
              .customSelect(
                "SELECT status, source_sha256 FROM runs WHERE id = '$id';",
              )
              .getSingle())
          .read<String>('status');

  test('recursive_triggers is ON after open', () async {
    final row = await db.customSelect('PRAGMA recursive_triggers;').getSingle();
    expect(row.read<int>('recursive_triggers'), 1);
  });

  for (final status in ['final', 'quarantined']) {
    test('INSERT OR REPLACE cannot overwrite a $status run', () async {
      await insertRun('run-locked', '2026-12-05', status);
      await expectLater(
        replaceRun('run-locked', '2026-12-05'),
        throwsA(isA<SqliteException>()),
      );
      expect(await runStatus('run-locked'), status);
    });
  }

  test('INSERT OR REPLACE cannot overwrite a stored parser profile', () async {
    await expectLater(
      db.customStatement(
        'INSERT OR REPLACE INTO parser_profiles '
        '(id, version_no, name, config_json, is_active, created_at) '
        "VALUES ('prof-1', 1, 'Mock', '{\"v\":2}', 1, '$nowIso');",
      ),
      throwsA(isA<SqliteException>()),
    );
    final row = await db
        .customSelect(
          "SELECT config_json FROM parser_profiles WHERE id = 'prof-1';",
        )
        .getSingle();
    expect(row.read<String>('config_json'), '{"v":1}');
  });

  test('INSERT OR REPLACE cannot overwrite an audit_log row', () async {
    const cols =
        '(seq, id, occurred_at, actor_id, actor_role, action_code, '
        'entity_type, entity_id, metadata_json, prev_hash, entry_hash)';
    await db.customStatement(
      'INSERT INTO audit_log $cols VALUES '
      "(1, 'evt-1', '$nowIso', 'u1', 'operator', 'run_finalized', 'run', "
      "'r1', '{}', '${'0' * 64}', '${'1' * 64}');",
    );
    await expectLater(
      db.customStatement(
        'INSERT OR REPLACE INTO audit_log $cols VALUES '
        "(1, 'evt-1', '$nowIso', 'u1', 'operator', 'forged', 'run', "
        "'r1', '{}', '${'0' * 64}', '${'2' * 64}');",
      ),
      throwsA(isA<SqliteException>()),
    );
    final row = await db
        .customSelect('SELECT action_code FROM audit_log WHERE seq = 1;')
        .getSingle();
    expect(row.read<String>('action_code'), 'run_finalized');
  });
}
