import 'package:drift/drift.dart';
import 'package:rating_core/rating_core.dart';
import 'package:sqlite3/sqlite3.dart';

import 'db_failure.dart';
import 'triggers.dart';

/// Runs SQLite's `PRAGMA integrity_check` on an open database or on a file,
/// and checks the required triggers and indexes. Any problem fails closed
/// with [DbFailureCode.corruptDatabase].
final class DbIntegrityChecker {
  const DbIntegrityChecker._();

  /// Checks an open database. `Ok` only if the pragma returns the single
  /// row `ok`.
  static Future<Result<void, DbFailure>> checkDatabase(
    GeneratedDatabase db,
  ) async {
    try {
      final rows = await db.customSelect('PRAGMA integrity_check;').get();
      return _evaluate(rows.map((r) => r.data.values.first).toList());
    } on SqliteException catch (e) {
      return Err(_corrupt('sqlite_${e.extendedResultCode}', e));
    }
  }

  /// Checks a database file opened read-only (the file is never changed).
  static Result<void, DbFailure> checkFile(String path) {
    Database? raw;
    try {
      raw = sqlite3.open(path, mode: OpenMode.readOnly);
      final rows = raw.select('PRAGMA integrity_check;');
      return _evaluate(rows.map((r) => r.values.first).toList());
    } on SqliteException catch (e) {
      return Err(_corrupt('sqlite_${e.extendedResultCode}', e));
    } finally {
      raw?.close();
    }
  }

  /// Verifies every required trigger and index by content (S14B).
  static Future<Result<void, DbFailure>> verifyTriggersPresent(
    GeneratedDatabase db,
  ) async {
    try {
      await DbTriggers.verifyInstalled(db);
      return const Ok(null);
    } on DbFailure catch (e) {
      return Err(e);
    } on SqliteException catch (e) {
      return Err(_corrupt('sqlite_${e.extendedResultCode}', e));
    }
  }

  static Result<void, DbFailure> _evaluate(List<Object?> values) {
    if (values.length == 1 && values.single == 'ok') {
      return const Ok(null);
    }
    // Detail is a count only: the pragma text can quote page contents.
    return Err(_corrupt('integrity_check_failed_${values.length}', null));
  }

  static DbFailure _corrupt(String detail, Object? cause) => DbFailure(
    code: DbFailureCode.corruptDatabase,
    operation: 'integrity_check',
    detailCode: detail,
    cause: cause,
  );
}
