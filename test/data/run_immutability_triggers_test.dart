import 'package:finsoft_rating/data/db/app_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

/// S14B B1/B2: rows and issues of a final or quarantined run can never be
/// inserted, changed, deleted, or moved in or out.
void main() {
  const nowIso = '2026-12-06T10:00:00.000Z';

  Future<void> seed(AppDatabase db) async {
    await db
        .into(db.employees)
        .insert(
          EmployeesCompanion.insert(
            id: 'emp-1',
            fullName: 'Aysel Məmmədova',
            nameKey: 'aysel məmmədova',
            isActive: 1,
            createdAt: nowIso,
            updatedAt: nowIso,
          ),
        );
    await db
        .into(db.parserProfiles)
        .insert(
          ParserProfilesCompanion.insert(
            id: 'prof-1',
            versionNo: 1,
            name: 'Mock',
            configJson: '{}',
            isActive: 1,
            createdAt: nowIso,
          ),
        );
    // Separate dates: at most one draft per date is allowed (S15).
    for (final (id, date) in [
      ('run-draft', '2026-12-04'),
      ('run-locked', '2026-12-05'),
    ]) {
      await db
          .into(db.runs)
          .insert(
            RunsCompanion.insert(
              id: id,
              runDate: date,
              versionNo: 1,
              status: 'draft',
              sourceSha256: 'a' * 64,
              parserProfileId: 'prof-1',
              grandTotalMinor: 0,
              rowsRead: 0,
              rowsApproved: 0,
              createdAt: nowIso,
            ),
          );
    }
    await db.customStatement(
      "INSERT INTO run_rows VALUES ('row-draft', 'run-draft', 'emp-1', 'A', 1, 100, 1, 1);",
    );
    await db.customStatement(
      "INSERT INTO run_rows VALUES ('row-locked', 'run-locked', 'emp-1', 'A', 1, 100, 1, 1);",
    );
    await db.customStatement(
      "INSERT INTO run_issues (id, run_id, issue_code, severity, params_json, confirmed) "
      "VALUES ('iss-draft', 'run-draft', 'zeroAmount', 'info', '{}', 0);",
    );
    await db.customStatement(
      "INSERT INTO run_issues (id, run_id, issue_code, severity, params_json, confirmed) "
      "VALUES ('iss-locked', 'run-locked', 'zeroAmount', 'info', '{}', 0);",
    );
  }

  final aborts = throwsA(isA<SqliteException>());

  for (final lockedStatus in ['final', 'quarantined']) {
    group('locked run status "$lockedStatus"', () {
      late AppDatabase db;

      setUp(() async {
        db = AppDatabase.inMemory();
        await seed(db);
        await db.customStatement(
          "UPDATE runs SET status = '$lockedStatus' WHERE id = 'run-locked';",
        );
      });
      tearDown(() => db.close());

      group('B1 run_rows', () {
        test('exploit: moving a draft row INTO the locked run fails', () async {
          await expectLater(
            db.customStatement(
              "UPDATE run_rows SET run_id = 'run-locked' WHERE id = 'row-draft';",
            ),
            aborts,
          );
          final row = await db
              .customSelect(
                "SELECT run_id FROM run_rows WHERE id = 'row-draft';",
              )
              .getSingle();
          expect(row.read<String>('run_id'), 'run-draft');
        });

        test('moving a locked row OUT of the run fails', () async {
          await expectLater(
            db.customStatement(
              "UPDATE run_rows SET run_id = 'run-draft' WHERE id = 'row-locked';",
            ),
            aborts,
          );
        });

        test('insert, update and delete on locked rows fail', () async {
          await expectLater(
            db.customStatement(
              "INSERT INTO run_rows VALUES ('row-new', 'run-locked', 'emp-1', 'A', 1, 1, 1, 1);",
            ),
            aborts,
          );
          await expectLater(
            db.customStatement(
              "UPDATE run_rows SET total_minor = 999 WHERE id = 'row-locked';",
            ),
            aborts,
          );
          await expectLater(
            db.customStatement("DELETE FROM run_rows WHERE id = 'row-locked';"),
            aborts,
          );
        });

        test('draft rows stay editable', () async {
          await db.customStatement(
            "UPDATE run_rows SET total_minor = 5 WHERE id = 'row-draft';",
          );
          await db.customStatement(
            "DELETE FROM run_rows WHERE id = 'row-draft';",
          );
        });
      });

      group('B2 run_issues', () {
        test('insert into the locked run fails', () async {
          await expectLater(
            db.customStatement(
              "INSERT INTO run_issues (id, run_id, issue_code, severity, params_json, confirmed) "
              "VALUES ('iss-new', 'run-locked', 'zeroAmount', 'info', '{}', 0);",
            ),
            aborts,
          );
        });

        test('update, move-in, move-out and delete fail', () async {
          await expectLater(
            db.customStatement(
              "UPDATE run_issues SET confirmed = 1 WHERE id = 'iss-locked';",
            ),
            aborts,
          );
          await expectLater(
            db.customStatement(
              "UPDATE run_issues SET run_id = 'run-locked' WHERE id = 'iss-draft';",
            ),
            aborts,
          );
          await expectLater(
            db.customStatement(
              "UPDATE run_issues SET run_id = 'run-draft' WHERE id = 'iss-locked';",
            ),
            aborts,
          );
          await expectLater(
            db.customStatement(
              "DELETE FROM run_issues WHERE id = 'iss-locked';",
            ),
            aborts,
          );
        });

        test('draft issues stay editable', () async {
          await db.customStatement(
            "UPDATE run_issues SET confirmed = 1, resolution_reason = 'x' WHERE id = 'iss-draft';",
          );
          await db.customStatement(
            "DELETE FROM run_issues WHERE id = 'iss-draft';",
          );
        });
      });
    });
  }
}
