/// Machine-readable failure codes for database engine and persistence errors.
enum DbFailureCode {
  corruptDatabase,
  migrationFailed,
  constraintViolation,
  immutableRecord,
  openFailed,
}

/// Typed database failure carrying only machine-readable codes and metadata.
final class DbFailure implements Exception {
  /// Creates a [DbFailure] with a typed [code] and optional metadata.
  const DbFailure({
    required this.code,
    this.operation,
    this.detailCode,
    this.cause,
  });

  /// Machine-readable failure category.
  final DbFailureCode code;

  /// Optional identifier of the failing database operation.
  final String? operation;

  /// Optional machine-readable sub-code (e.g., SQLite error or pragma name).
  final String? detailCode;

  /// Optional underlying exception object for diagnostics.
  final Object? cause;

  @override
  String toString() =>
      'DbFailure(code: ${code.name}, operation: $operation, detailCode: $detailCode)';
}
