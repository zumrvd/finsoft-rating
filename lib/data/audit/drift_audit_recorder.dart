import 'package:rating_core/rating_core.dart';

import '../../application/ports/actor.dart';
import '../../application/ports/app_failure.dart';
import '../../application/ports/audit_recorder.dart';
import 'audit_log_service.dart';

/// [AuditRecorder] on the SQLite audit chain. A failed write comes back as
/// an [AuditFailure] with the error's type name only (its message could
/// hold data), so the caller can refuse the decision instead of losing it.
final class DriftAuditRecorder implements AuditRecorder {
  /// Creates a [DriftAuditRecorder] over [service].
  const DriftAuditRecorder(this.service);

  /// The hash-chained log.
  final AuditLogService service;

  @override
  Future<Result<void, AuditFailure>> record({
    required Actor actor,
    required String actionCode,
    required String entityType,
    required String entityId,
    Map<String, Object?> metadata = const {},
  }) async {
    try {
      await service.append(
        actorId: actor.id,
        actorRole: actor.role,
        actionCode: actionCode,
        entityType: entityType,
        entityId: entityId,
        metadata: metadata,
      );
      return const Ok(null);
    } on Exception catch (e) {
      return Err(
        AuditFailure(
          code: AuditFailureCode.writeFailed,
          detailCode: e.runtimeType.toString(),
          cause: e,
        ),
      );
    }
  }
}
