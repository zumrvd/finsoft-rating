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

/// Machine-readable failure codes for roster and alias operations.
enum RosterFailureCode {
  emptyName,
  nameTooLong,
  formulaInjectionPrefix,
  duplicateActiveName,
  duplicateAlias,
  nameCollidesWithAlias,
  duplicateExternalId,
  employeeNotFound,
  aliasNotFound,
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
