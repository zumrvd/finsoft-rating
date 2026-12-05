import 'package:drift/drift.dart';

import 'db_failure.dart';

/// SQLite indexes and immutability triggers installed on schema creation.
final class DbTriggers {
  const DbTriggers._();

  /// Required trigger names verified on every database open.
  static const List<String> requiredTriggerNames = [
    'trg_audit_log_no_update',
    'trg_audit_log_no_delete',
    'trg_runs_final_no_update',
    'trg_runs_final_no_delete',
    'trg_run_rows_final_no_insert',
    'trg_run_rows_final_no_update',
    'trg_run_rows_final_no_delete',
  ];

  static const List<String> _ddlStatements = [
    // Partial unique index: at most one active employee may share a name_key.
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_employees_active_name_key '
        'ON employees(name_key) WHERE is_active = 1;',
    // Audit log is strictly append-only.
    'CREATE TRIGGER trg_audit_log_no_update '
        'BEFORE UPDATE ON audit_log '
        'BEGIN '
        "  SELECT RAISE(ABORT, 'audit_log is append-only'); "
        'END;',
    'CREATE TRIGGER trg_audit_log_no_delete '
        'BEFORE DELETE ON audit_log '
        'BEGIN '
        "  SELECT RAISE(ABORT, 'audit_log is append-only'); "
        'END;',
    // Finalized runs are strictly immutable.
    'CREATE TRIGGER trg_runs_final_no_update '
        'BEFORE UPDATE ON runs '
        "WHEN OLD.status = 'final' "
        'BEGIN '
        "  SELECT RAISE(ABORT, 'finalized run is immutable'); "
        'END;',
    'CREATE TRIGGER trg_runs_final_no_delete '
        'BEFORE DELETE ON runs '
        "WHEN OLD.status = 'final' "
        'BEGIN '
        "  SELECT RAISE(ABORT, 'finalized run is immutable'); "
        'END;',
    // Rows of a finalized run cannot be inserted, modified, or deleted.
    'CREATE TRIGGER trg_run_rows_final_no_insert '
        'BEFORE INSERT ON run_rows '
        "WHEN (SELECT status FROM runs WHERE id = NEW.run_id) = 'final' "
        'BEGIN '
        "  SELECT RAISE(ABORT, 'cannot add rows to finalized run'); "
        'END;',
    'CREATE TRIGGER trg_run_rows_final_no_update '
        'BEFORE UPDATE ON run_rows '
        "WHEN (SELECT status FROM runs WHERE id = OLD.run_id) = 'final' "
        'BEGIN '
        "  SELECT RAISE(ABORT, 'cannot modify rows of finalized run'); "
        'END;',
    'CREATE TRIGGER trg_run_rows_final_no_delete '
        'BEFORE DELETE ON run_rows '
        "WHEN (SELECT status FROM runs WHERE id = OLD.run_id) = 'final' "
        'BEGIN '
        "  SELECT RAISE(ABORT, 'cannot delete rows of finalized run'); "
        'END;',
  ];

  /// Creates the partial unique index and all immutability triggers.
  static Future<void> install(GeneratedDatabase db) async {
    for (final ddl in _ddlStatements) {
      await db.customStatement(ddl);
    }
  }

  /// Verifies that all required immutability triggers exist in `sqlite_master`.
  static Future<void> verifyInstalled(GeneratedDatabase db) async {
    final rows = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'trigger';",
        )
        .get();
    final installed = rows.map((row) => row.read<String>('name')).toSet();
    for (final name in requiredTriggerNames) {
      if (!installed.contains(name)) {
        throw DbFailure(
          code: DbFailureCode.openFailed,
          operation: 'verify_triggers',
          detailCode: 'missing_trigger_$name',
        );
      }
    }
  }
}
