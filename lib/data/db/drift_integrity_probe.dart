import 'package:rating_core/rating_core.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../application/ports/integrity_probe.dart';
import '../audit/audit_log_service.dart';
import 'app_database.dart';
import 'db_integrity_checker.dart';

/// [IntegrityProbe] on the app's SQLite database.
final class DriftIntegrityProbe implements IntegrityProbe {
  /// Creates a [DriftIntegrityProbe].
  const DriftIntegrityProbe(this._db, this._audit);

  final AppDatabase _db;
  final AuditLogService _audit;

  @override
  Future<String?> checkDatabase() async =>
      switch (await DbIntegrityChecker.checkDatabase(_db)) {
        Ok() => null,
        Err(:final error) => error.detailCode ?? error.code.name,
      };

  @override
  Future<String?> checkTriggers() async =>
      switch (await DbIntegrityChecker.verifyTriggersPresent(_db)) {
        Ok() => null,
        Err(:final error) => error.detailCode ?? error.code.name,
      };

  @override
  Future<AuditChainStatus> checkAuditChain() async {
    try {
      final r = await _audit.verifyChain();
      return AuditChainStatus(
        isValid: r.isValid,
        totalEntries: r.totalEntries,
        brokenAtSeq: r.brokenAtSeq,
        tailAnchorMatched: r.tailAnchorMatched,
      );
    } on SqliteException catch (e) {
      // Reported as a failed check, never swallowed.
      return AuditChainStatus(
        isValid: false,
        totalEntries: 0,
        errorCode: 'sqlite_${e.extendedResultCode}',
      );
    }
  }
}
