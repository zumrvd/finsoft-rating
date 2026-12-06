import 'package:rating_core/rating_core.dart';

import 'actor.dart';
import 'app_failure.dart';

/// One immutable version of a parser profile.
final class ParserProfileRecord {
  /// Creates a [ParserProfileRecord].
  const ParserProfileRecord({
    required this.id,
    required this.versionNo,
    required this.name,
    required this.configJson,
    required this.isActive,
    required this.createdAt,
  });

  /// UUID of this exact version (runs reference it).
  final String id;

  /// Monotonic version number (`>= 1`).
  final int versionNo;

  /// Profile name.
  final String name;

  /// JSON object with the layout/status configuration.
  final String configJson;

  /// Whether this is the version used for new runs.
  final bool isActive;

  /// UTC creation timestamp.
  final DateTime createdAt;
}

/// Persistence port for versioned, immutable parser profiles.
abstract interface class ProfileRepository {
  /// Returns the active profile version, or `noActiveProfile`.
  Future<Result<ParserProfileRecord, AppFailure>> getActiveProfile();

  /// Returns the exact profile version [id] (active or not).
  Future<Result<ParserProfileRecord, AppFailure>> getProfileById(String id);

  /// Lists every version, newest first.
  Future<Result<List<ParserProfileRecord>, AppFailure>> listProfiles();

  /// Inserts version `latest + 1`, marks it active and every earlier version
  /// inactive. Earlier versions are never changed otherwise.
  Future<Result<ParserProfileRecord, AppFailure>> saveNewProfileVersion({
    required String name,
    required String configJson,
    required Actor actor,
  });

  /// Inserts the built-in default profile when no profile exists yet, and
  /// returns the active profile.
  Future<Result<ParserProfileRecord, AppFailure>> ensureDefaultProfileExists(
    Actor actor,
  );
}
