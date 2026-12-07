/// Base class for typed, machine-readable application failures.
///
/// Subclasses carry only machine-readable codes and metadata—never user-facing
/// prose—so the presentation layer can localize messages cleanly.
abstract base class AppFailure implements Exception {
  /// Creates an [AppFailure].
  const AppFailure({this.detailCode, this.cause});

  /// Optional machine-readable sub-code for diagnostics.
  final String? detailCode;

  /// Optional underlying exception object.
  final Object? cause;
}

/// Machine-readable failure codes for roster operations.
enum RosterFailureCode {
  emptyName,
  nameTooLong,
  formulaInjectionPrefix,

  /// The name is not `ad. soyad` in lower-case English letters (A-020).
  invalidNameFormat,
  duplicateActiveName,
  duplicateExternalId,
  employeeNotFound,
  databaseError,
}

/// Typed failure returned by [RosterRepository] operations.
final class RosterFailure extends AppFailure {
  /// Creates a [RosterFailure] with a typed [code].
  const RosterFailure({required this.code, super.detailCode, super.cause});

  /// Machine-readable roster failure category.
  final RosterFailureCode code;

  @override
  String toString() =>
      'RosterFailure(code: ${code.name}, detailCode: $detailCode)';
}

/// Machine-readable failure codes for run persistence operations.
enum RunFailureCode {
  /// No run exists with the given ID.
  runNotFound,

  /// The run is not a `draft` (it is `final` or `quarantined`).
  notDraft,

  /// The `(runDate, versionNo)` pair is taken by a final or other run, or
  /// [versionNo] is not the next version for the date.
  versionConflict,

  /// A corrected run (`versionNo > 1`) lacks a non-empty reason.
  correctionReasonRequired,

  /// `supersedesRunId` is missing, unknown, or not the latest final run of
  /// the same date (or given for a `v1` run).
  invalidSupersedesRun,

  /// The ranking is not exportable (`canExport` is false).
  rankingNotExportable,

  /// Ranking date, source hash, or version does not match the draft.
  rankingMismatch,

  /// A required text input (hash, path, reason code) is empty or malformed.
  invalidInput,

  /// A resolved issue of the ranking has no recorded decision, or its
  /// decision has no reason (AGENTS §2.2: the user decides and records why).
  decisionMissing,

  /// Underlying SQLite or schema failure.
  databaseError,
}

/// Typed failure returned by `RunRepository` operations.
final class RunFailure extends AppFailure {
  /// Creates a [RunFailure] with a typed [code].
  const RunFailure({required this.code, super.detailCode, super.cause});

  /// Machine-readable run failure category.
  final RunFailureCode code;

  @override
  String toString() =>
      'RunFailure(code: ${code.name}, detailCode: $detailCode)';
}

/// Machine-readable failure codes for parser profile operations.
enum ProfileFailureCode {
  /// No profile exists with the given ID.
  profileNotFound,

  /// No profile is marked active.
  noActiveProfile,

  /// Profile name is empty after trimming.
  emptyName,

  /// `configJson` is not a JSON object.
  invalidConfigJson,

  /// Underlying SQLite or schema failure.
  databaseError,
}

/// Typed failure returned by `ProfileRepository` operations.
final class ProfileFailure extends AppFailure {
  /// Creates a [ProfileFailure] with a typed [code].
  const ProfileFailure({required this.code, super.detailCode, super.cause});

  /// Machine-readable profile failure category.
  final ProfileFailureCode code;

  @override
  String toString() =>
      'ProfileFailure(code: ${code.name}, detailCode: $detailCode)';
}

/// Machine-readable failure codes for settings operations.
enum SettingsFailureCode {
  /// The key is not a known setting.
  unknownKey,

  /// The value has the wrong type or is out of range (on write), or a stored
  /// value is unreadable (on load; `detailCode` names the key).
  invalidValue,

  /// Underlying SQLite or schema failure.
  databaseError,
}

/// Typed failure returned by `SettingsRepository` operations.
final class SettingsFailure extends AppFailure {
  /// Creates a [SettingsFailure] with a typed [code].
  const SettingsFailure({required this.code, super.detailCode, super.cause});

  /// Machine-readable settings failure category.
  final SettingsFailureCode code;

  @override
  String toString() =>
      'SettingsFailure(code: ${code.name}, detailCode: $detailCode)';
}

/// Machine-readable failure codes for audit writes.
enum AuditFailureCode {
  /// The entry could not be appended (SQLite or chain failure).
  writeFailed,
}

/// Typed failure returned by `AuditRecorder`.
final class AuditFailure extends AppFailure {
  /// Creates an [AuditFailure] with a typed [code].
  const AuditFailure({required this.code, super.detailCode, super.cause});

  /// Machine-readable audit failure category.
  final AuditFailureCode code;

  @override
  String toString() =>
      'AuditFailure(code: ${code.name}, detailCode: $detailCode)';
}
