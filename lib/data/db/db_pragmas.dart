import 'package:drift/drift.dart';

import 'db_failure.dart';

/// Minimum SQLite version required for `STRICT` tables (3.37.0).
const int minSqliteMajor = 3;
const int minSqliteMinor = 37;

/// Applies and verifies required SQLite engine PRAGMAs on an open connection.
final class DbPragmas {
  const DbPragmas._();

  /// Applies `foreign_keys = ON`, `recursive_triggers = ON`, `synchronous = FULL`,
  /// and `journal_mode = WAL`
  /// (for file-backed databases), then verifies each setting and SQLite version.
  static Future<void> applyAndVerify(
    GeneratedDatabase db, {
    required bool isInMemory,
  }) async {
    await _verifySqliteVersion(db);

    await db.customStatement('PRAGMA foreign_keys = ON;');
    final fkRows = await db.customSelect('PRAGMA foreign_keys;').get();
    final fkValue = _singleIntPragma(fkRows, 'foreign_keys');
    if (fkValue != 1) {
      throw const DbFailure(
        code: DbFailureCode.openFailed,
        operation: 'pragma_foreign_keys',
        detailCode: 'foreign_keys_not_enabled',
      );
    }

    // REPLACE deletes the conflicting row; only with recursive_triggers ON
    // does that implicit delete fire the BEFORE DELETE immutability guards.
    await db.customStatement('PRAGMA recursive_triggers = ON;');
    final recRows = await db.customSelect('PRAGMA recursive_triggers;').get();
    if (_singleIntPragma(recRows, 'recursive_triggers') != 1) {
      throw const DbFailure(
        code: DbFailureCode.openFailed,
        operation: 'pragma_recursive_triggers',
        detailCode: 'recursive_triggers_not_enabled',
      );
    }

    await db.customStatement('PRAGMA synchronous = FULL;');
    final syncRows = await db.customSelect('PRAGMA synchronous;').get();
    final syncValue = _singleIntPragma(syncRows, 'synchronous');
    // synchronous = FULL corresponds to integer 2 in SQLite.
    if (syncValue != 2) {
      throw const DbFailure(
        code: DbFailureCode.openFailed,
        operation: 'pragma_synchronous',
        detailCode: 'synchronous_not_full',
      );
    }

    final journalRows = await db
        .customSelect('PRAGMA journal_mode = WAL;')
        .get();
    final journalMode = _singleStringPragma(
      journalRows,
      'journal_mode',
    ).toLowerCase();
    final expectedMode = isInMemory ? 'memory' : 'wal';
    if (journalMode != expectedMode) {
      throw DbFailure(
        code: DbFailureCode.openFailed,
        operation: 'pragma_journal_mode',
        detailCode: 'unexpected_journal_mode_$journalMode',
      );
    }
  }

  static Future<void> _verifySqliteVersion(GeneratedDatabase db) async {
    final rows = await db
        .customSelect('SELECT sqlite_version() AS version;')
        .get();
    if (rows.isEmpty) {
      throw const DbFailure(
        code: DbFailureCode.openFailed,
        operation: 'sqlite_version',
        detailCode: 'missing_version',
      );
    }
    final version = rows.first.read<String>('version');
    if (!isSqliteVersionAtLeast(version, minSqliteMajor, minSqliteMinor)) {
      throw DbFailure(
        code: DbFailureCode.openFailed,
        operation: 'sqlite_version',
        detailCode: 'unsupported_version_$version',
      );
    }
  }

  /// Returns true when [version] (`major.minor.patch`) is >= [major].[minor].
  static bool isSqliteVersionAtLeast(String version, int major, int minor) {
    final parts = version.split('.');
    if (parts.length < 2) {
      return false;
    }
    final parsedMajor = int.tryParse(parts[0]);
    final parsedMinor = int.tryParse(parts[1]);
    if (parsedMajor == null || parsedMinor == null) {
      return false;
    }
    return parsedMajor > major ||
        (parsedMajor == major && parsedMinor >= minor);
  }

  static int _singleIntPragma(List<QueryRow> rows, String name) {
    if (rows.isEmpty) {
      throw DbFailure(
        code: DbFailureCode.openFailed,
        operation: 'pragma_$name',
        detailCode: 'empty_pragma_result',
      );
    }
    return rows.first.read<int>(name);
  }

  static String _singleStringPragma(List<QueryRow> rows, String name) {
    if (rows.isEmpty) {
      throw DbFailure(
        code: DbFailureCode.openFailed,
        operation: 'pragma_$name',
        detailCode: 'empty_pragma_result',
      );
    }
    return rows.first.read<String>(name);
  }
}
