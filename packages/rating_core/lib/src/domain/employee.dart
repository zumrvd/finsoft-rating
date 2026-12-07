import '../names/name_normalizer.dart';

/// Employee master record in the rating roster.
final class Employee {
  /// Creates a validated [Employee].
  ///
  /// [id] must not be empty or whitespace-only. [fullName] is normalized via
  /// [normalizeDisplayName] and must be non-empty and within
  /// [maxEmployeeNameLength] runes. Throws [ArgumentError] otherwise.
  Employee({
    required this.id,
    required String fullName,
    this.externalId,
    required this.isActive,
  }) : fullName = _validateFullName(fullName) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'Employee id must not be empty.');
    }
  }

  static String _validateFullName(String raw) {
    final normalized = normalizeDisplayName(raw);
    if (normalized.isEmpty) {
      throw ArgumentError.value(
        raw,
        'fullName',
        'Employee fullName must not be empty.',
      );
    }
    if (isDisplayNameTooLong(normalized)) {
      throw ArgumentError.value(
        raw,
        'fullName',
        'Employee fullName exceeds $maxEmployeeNameLength runes.',
      );
    }
    return normalized;
  }

  /// Internal immutable identifier of the employee.
  final String id;

  /// Canonical roster spelling used in exports, normalized via
  /// [normalizeDisplayName].
  final String fullName;

  /// Optional external system employee identifier (e.g. from FinSoft).
  final String? externalId;

  /// Whether the employee is active in the current roster.
  final bool isActive;

  /// Deterministic matching key derived from [fullName] via [buildNameKey].
  String get nameKey => buildNameKey(fullName);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Employee &&
          id == other.id &&
          fullName == other.fullName &&
          externalId == other.externalId &&
          isActive == other.isActive);

  @override
  int get hashCode => Object.hash(id, fullName, externalId, isActive);

  @override
  String toString() =>
      'Employee(id: $id, fullName: $fullName, externalId: $externalId, '
      'isActive: $isActive)';
}

/// Immutable point-in-time snapshot of roster [employees]. There are no
/// aliases: input names must match roster spelling exactly (A-018).
final class RosterSnapshot {
  /// Creates an immutable [RosterSnapshot] wrapping [employees].
  RosterSnapshot({List<Employee> employees = const <Employee>[]})
    : employees = List<Employee>.unmodifiable(employees);

  /// Unmodifiable list of roster employees.
  final List<Employee> employees;
}
