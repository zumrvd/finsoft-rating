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
    'trg_run_issues_final_no_insert',
    'trg_run_issues_final_no_update',
    'trg_run_issues_final_no_delete',
    'trg_parser_profiles_no_content_update',
    'trg_parser_profiles_no_delete',
  ];

  /// SQL condition: the run [runIdRef] is final or quarantined (locked).
  static String _isLocked(String runIdRef) =>
      "(SELECT status FROM runs WHERE id = $runIdRef) IN ('final', 'quarantined')";

  /// Insert/update/delete guards for a child table of `runs`.
  static List<String> _lockedChildTriggers(String table, String noun) => [
    'CREATE TRIGGER trg_${table}_final_no_insert '
        'BEFORE INSERT ON $table '
        'WHEN ${_isLocked('NEW.run_id')} '
        'BEGIN '
        "  SELECT RAISE(ABORT, 'cannot add $noun to finalized run'); "
        'END;',
    'CREATE TRIGGER trg_${table}_final_no_update '
        'BEFORE UPDATE ON $table '
        'WHEN ${_isLocked('OLD.run_id')} OR ${_isLocked('NEW.run_id')} '
        'BEGIN '
        "  SELECT RAISE(ABORT, 'cannot modify $noun of finalized run'); "
        'END;',
    'CREATE TRIGGER trg_${table}_final_no_delete '
        'BEFORE DELETE ON $table '
        'WHEN ${_isLocked('OLD.run_id')} '
        'BEGIN '
        "  SELECT RAISE(ABORT, 'cannot delete $noun of finalized run'); "
        'END;',
  ];

  static final List<String> _ddlStatements = [
    // Partial unique index: at most one active employee may share a name_key.
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_employees_active_name_key '
        'ON employees(name_key) WHERE is_active = 1;',
    // An external ID belongs to at most one employee, active or not: core
    // matches external IDs across inactive employees too (S16A).
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_employees_external_id '
        'ON employees(external_id) '
        'WHERE external_id IS NOT NULL;',
    // (run_date, version_no) is unique among live runs; a quarantined run
    // keeps its row as evidence but frees the number for a re-run.
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_runs_date_version_live '
        "ON runs(run_date, version_no) WHERE status <> 'quarantined';",
    // At most one draft run per date (S15).
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_runs_one_draft_per_date '
        "ON runs(run_date) WHERE status = 'draft';",
    // Parser profile versions are unique and at most one is active (S15).
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_parser_profiles_version_no '
        'ON parser_profiles(version_no);',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_parser_profiles_one_active '
        'ON parser_profiles(is_active) WHERE is_active = 1;',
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
    // A stored profile version never changes; only its is_active flag may
    // move when a newer version is saved.
    'CREATE TRIGGER trg_parser_profiles_no_content_update '
        'BEFORE UPDATE OF id, version_no, name, config_json, created_at '
        'ON parser_profiles '
        'BEGIN '
        "  SELECT RAISE(ABORT, 'parser profile version is immutable'); "
        'END;',
    'CREATE TRIGGER trg_parser_profiles_no_delete '
        'BEFORE DELETE ON parser_profiles '
        'BEGIN '
        "  SELECT RAISE(ABORT, 'parser profile version is immutable'); "
        'END;',
    // Finalized and quarantined runs are strictly immutable.
    'CREATE TRIGGER trg_runs_final_no_update '
        'BEFORE UPDATE ON runs '
        "WHEN OLD.status IN ('final', 'quarantined') "
        'BEGIN '
        "  SELECT RAISE(ABORT, 'finalized run is immutable'); "
        'END;',
    'CREATE TRIGGER trg_runs_final_no_delete '
        'BEFORE DELETE ON runs '
        "WHEN OLD.status IN ('final', 'quarantined') "
        'BEGIN '
        "  SELECT RAISE(ABORT, 'finalized run is immutable'); "
        'END;',
    // Rows of a finalized or quarantined run cannot be inserted, modified,
    // deleted, or moved in or out (both OLD and NEW run are checked).
    ..._lockedChildTriggers('run_rows', 'rows'),
    // Issues of a finalized or quarantined run follow the same rule.
    ..._lockedChildTriggers('run_issues', 'issues'),
  ];

  /// Name of the partial unique index on active employee name keys.
  static const String activeNameKeyIndex = 'idx_employees_active_name_key';

  /// Name of the unique index on non-null external IDs (all employees).
  static const String externalIdIndex = 'idx_employees_external_id';

  /// Every index verified on open, by name.
  static const List<String> requiredIndexNames = [
    activeNameKeyIndex,
    externalIdIndex,
    'idx_runs_date_version_live',
    'idx_runs_one_draft_per_date',
    'idx_parser_profiles_version_no',
    'idx_parser_profiles_one_active',
  ];

  /// Normalizes SQL for content comparison: collapses whitespace, trims, drops
  /// a trailing `;` and `IF NOT EXISTS` (SQLite strips both when it stores
  /// DDL in `sqlite_master`).
  static String normalizeSql(String sql) {
    var out = sql.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (out.endsWith(';')) {
      out = out.substring(0, out.length - 1).trim();
    }
    return out.replaceFirst('IF NOT EXISTS ', '');
  }

  /// Expected DDL keyed by object name, parsed from [_ddlStatements].
  static Map<String, String> _expectedByName(String type) {
    final pattern = RegExp(
      type == 'trigger'
          ? r'^CREATE TRIGGER (\w+)'
          : r'^CREATE (?:UNIQUE )?INDEX (?:IF NOT EXISTS )?(\w+)',
    );
    final result = <String, String>{};
    for (final ddl in _ddlStatements) {
      final match = pattern.firstMatch(ddl);
      if (match != null) {
        result[match.group(1)!] = normalizeSql(ddl);
      }
    }
    return result;
  }

  /// Creates the required indexes and all immutability triggers.
  static Future<void> install(GeneratedDatabase db) async {
    for (final ddl in _ddlStatements) {
      await db.customStatement(ddl);
    }
  }

  /// Verifies every required trigger and every required index exist in
  /// `sqlite_master` with exactly the expected SQL (whitespace-insensitive),
  /// so a renamed-but-gutted trigger fails closed.
  static Future<void> verifyInstalled(GeneratedDatabase db) async {
    final rows = await db
        .customSelect(
          "SELECT type, name, sql FROM sqlite_master "
          "WHERE type IN ('trigger', 'index') AND sql IS NOT NULL;",
        )
        .get();
    final installed = <String, String>{
      for (final row in rows)
        '${row.read<String>('type')}:${row.read<String>('name')}': normalizeSql(
          row.read<String>('sql'),
        ),
    };

    final expectedTriggers = _expectedByName('trigger');
    for (final name in requiredTriggerNames) {
      _checkObject(installed, 'trigger', name, expectedTriggers[name]!);
    }
    final expectedIndexes = _expectedByName('index');
    for (final name in requiredIndexNames) {
      _checkObject(installed, 'index', name, expectedIndexes[name]!);
    }
  }

  static void _checkObject(
    Map<String, String> installed,
    String type,
    String name,
    String expectedSql,
  ) {
    final actual = installed['$type:$name'];
    if (actual == null) {
      throw DbFailure(
        code: DbFailureCode.openFailed,
        operation: 'verify_triggers',
        detailCode: 'missing_${type}_$name',
      );
    }
    if (actual != expectedSql) {
      throw DbFailure(
        code: DbFailureCode.openFailed,
        operation: 'verify_triggers',
        detailCode: 'altered_${type}_$name',
      );
    }
  }
}
