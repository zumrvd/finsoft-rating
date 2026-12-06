import 'package:drift/drift.dart';
import 'package:finsoft_rating/data/audit/audit_log_service.dart';
import 'package:finsoft_rating/data/db/app_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  const nowIso = '2026-12-05T10:00:00.000Z';

  Future<void> seedEmployeeAndProfile(AppDatabase db) async {
    await db
        .into(db.employees)
        .insert(
          EmployeesCompanion.insert(
            id: 'emp-1',
            fullName: 'Aysel Mammadova',
            nameKey: 'aysel mammadova',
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
            name: 'Default',
            configJson: '{}',
            isActive: 1,
            createdAt: nowIso,
          ),
        );
  }

  group('Schema CHECK constraints & partial unique index', () {
    test(
      'rejects invalid status, negative rows_read, and invalid is_active',
      () async {
        final db = AppDatabase.inMemory();
        addTearDown(db.close);
        await seedEmployeeAndProfile(db);

        // Invalid is_active on employees
        await expectLater(
          db
              .into(db.employees)
              .insert(
                EmployeesCompanion.insert(
                  id: 'emp-bad',
                  fullName: 'Test User',
                  nameKey: 'test user',
                  isActive: 2,
                  createdAt: nowIso,
                  updatedAt: nowIso,
                ),
              ),
          throwsA(isA<SqliteException>()),
        );

        // Invalid status on runs
        await expectLater(
          db
              .into(db.runs)
              .insert(
                RunsCompanion.insert(
                  id: 'run-bad-status',
                  runDate: '2026-12-05',
                  versionNo: 1,
                  status: 'archived',
                  sourceSha256: 'a' * 64,
                  parserProfileId: 'prof-1',
                  grandTotalMinor: 0,
                  rowsRead: 0,
                  rowsApproved: 0,
                  createdAt: nowIso,
                ),
              ),
          throwsA(isA<SqliteException>()),
        );

        // Negative rows_read on runs
        await expectLater(
          db
              .into(db.runs)
              .insert(
                RunsCompanion.insert(
                  id: 'run-neg-rows',
                  runDate: '2026-12-05',
                  versionNo: 1,
                  status: 'draft',
                  sourceSha256: 'a' * 64,
                  parserProfileId: 'prof-1',
                  grandTotalMinor: 0,
                  rowsRead: -1,
                  rowsApproved: 0,
                  createdAt: nowIso,
                ),
              ),
          throwsA(isA<SqliteException>()),
        );
      },
    );

    test(
      'partial unique index blocks duplicate active name_key but allows inactive',
      () async {
        final db = AppDatabase.inMemory();
        addTearDown(db.close);
        await seedEmployeeAndProfile(db);

        // Duplicate active name_key must fail.
        await expectLater(
          db
              .into(db.employees)
              .insert(
                EmployeesCompanion.insert(
                  id: 'emp-2',
                  fullName: 'Aysel Mammadova',
                  nameKey: 'aysel mammadova',
                  isActive: 1,
                  createdAt: nowIso,
                  updatedAt: nowIso,
                ),
              ),
          throwsA(isA<SqliteException>()),
        );

        // Same name_key with is_active = 0 must succeed.
        await db
            .into(db.employees)
            .insert(
              EmployeesCompanion.insert(
                id: 'emp-3',
                fullName: 'Aysel Mammadova',
                nameKey: 'aysel mammadova',
                isActive: 0,
                createdAt: nowIso,
                updatedAt: nowIso,
              ),
            );
        final all = await db.select(db.employees).get();
        expect(all.length, 2);
      },
    );
  });

  group('Immutability triggers', () {
    test(
      'draft runs and run_rows can update and finalize once; final runs/run_rows block mutation',
      () async {
        final db = AppDatabase.inMemory();
        addTearDown(db.close);
        await seedEmployeeAndProfile(db);

        await db
            .into(db.runs)
            .insert(
              RunsCompanion.insert(
                id: 'run-1',
                runDate: '2026-12-05',
                versionNo: 1,
                status: 'draft',
                sourceSha256: 'a' * 64,
                parserProfileId: 'prof-1',
                grandTotalMinor: 10000,
                rowsRead: 1,
                rowsApproved: 1,
                createdAt: nowIso,
              ),
            );

        await db
            .into(db.runRows)
            .insert(
              RunRowsCompanion.insert(
                id: 'rr-1',
                runId: 'run-1',
                employeeId: 'emp-1',
                employeeNameSnapshot: 'Aysel Mammadova',
                rank: 1,
                totalMinor: 10000,
                approvedRowCount: 1,
                isActiveSnapshot: 1,
              ),
            );

        // Draft run_rows and runs can be updated before finalization.
        await (db.update(db.runRows)..where((t) => t.id.equals('rr-1'))).write(
          const RunRowsCompanion(totalMinor: Value(12500)),
        );
        await (db.update(db.runs)..where((t) => t.id.equals('run-1'))).write(
          RunsCompanion(
            status: const Value('final'),
            grandTotalMinor: const Value(12500),
            outputSha256: Value('b' * 64),
            finalizedAt: const Value(nowIso),
          ),
        );

        // Now status = 'final': UPDATE on runs must abort.
        await expectLater(
          (db.update(db.runs)..where((t) => t.id.equals('run-1'))).write(
            const RunsCompanion(grandTotalMinor: Value(999)),
          ),
          throwsA(
            isA<SqliteException>().having(
              (e) => e.message,
              'message',
              contains('finalized run is immutable'),
            ),
          ),
        );

        // DELETE on final runs must abort.
        await expectLater(
          (db.delete(db.runs)..where((t) => t.id.equals('run-1'))).go(),
          throwsA(
            isA<SqliteException>().having(
              (e) => e.message,
              'message',
              contains('finalized run is immutable'),
            ),
          ),
        );

        // INSERT into run_rows for final run must abort.
        await expectLater(
          db
              .into(db.runRows)
              .insert(
                RunRowsCompanion.insert(
                  id: 'rr-2',
                  runId: 'run-1',
                  employeeId: 'emp-1',
                  employeeNameSnapshot: 'Aysel Mammadova',
                  rank: 2,
                  totalMinor: 0,
                  approvedRowCount: 0,
                  isActiveSnapshot: 1,
                ),
              ),
          throwsA(
            isA<SqliteException>().having(
              (e) => e.message,
              'message',
              contains('cannot add rows to finalized run'),
            ),
          ),
        );

        // UPDATE on run_rows for final run must abort.
        await expectLater(
          (db.update(db.runRows)..where((t) => t.id.equals('rr-1'))).write(
            const RunRowsCompanion(totalMinor: Value(1)),
          ),
          throwsA(
            isA<SqliteException>().having(
              (e) => e.message,
              'message',
              contains('cannot modify rows of finalized run'),
            ),
          ),
        );

        // DELETE on run_rows for final run must abort.
        await expectLater(
          (db.delete(db.runRows)..where((t) => t.id.equals('rr-1'))).go(),
          throwsA(
            isA<SqliteException>().having(
              (e) => e.message,
              'message',
              contains('cannot delete rows of finalized run'),
            ),
          ),
        );
      },
    );

    test('audit_log blocks UPDATE and DELETE via triggers', () async {
      final db = AppDatabase.inMemory();
      addTearDown(db.close);

      final audit = AuditLogService(
        db,
        nowUtc: () => DateTime.utc(2026, 12, 5, 10, 0),
        nextId: () => 'audit-1',
      );
      await audit.append(
        actorId: 'op-1',
        actorRole: 'operator',
        actionCode: 'RUN_CREATED',
        entityType: 'run',
        entityId: 'run-1',
      );

      await expectLater(
        (db.update(db.auditLog)..where((t) => t.id.equals('audit-1'))).write(
          const AuditLogCompanion(actionCode: Value('TAMPERED')),
        ),
        throwsA(
          isA<SqliteException>().having(
            (e) => e.message,
            'message',
            contains('audit_log is append-only'),
          ),
        ),
      );

      await expectLater(
        (db.delete(db.auditLog)..where((t) => t.id.equals('audit-1'))).go(),
        throwsA(
          isA<SqliteException>().having(
            (e) => e.message,
            'message',
            contains('audit_log is append-only'),
          ),
        ),
      );
    });
  });
}
