import 'package:rating_core/rating_core.dart';

import 'actor.dart';
import 'app_failure.dart';

/// Appends one entry to the hash-chained audit log, for decisions that no
/// repository write already records (review approvals, allowances, edits).
/// [metadata] holds codes, counts and IDs only; amounts only where an owner
/// amendment asks for them (A-023: an allowed red row).
abstract interface class AuditRecorder {
  /// Records [actionCode] on [entityType] / [entityId] by [actor].
  Future<Result<void, AuditFailure>> record({
    required Actor actor,
    required String actionCode,
    required String entityType,
    required String entityId,
    Map<String, Object?> metadata,
  });
}
