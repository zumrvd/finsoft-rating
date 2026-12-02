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

/// Confirmed alternate spelling mapped to an [Employee].
final class EmployeeAlias {
  /// Creates a validated [EmployeeAlias].
  ///
  /// [id] and [employeeId] must not be empty or whitespace-only. [aliasName]
  /// is normalized via [normalizeDisplayName] and must be non-empty. Throws
  /// [ArgumentError] otherwise.
  EmployeeAlias({
    required this.id,
    required this.employeeId,
    required String aliasName,
  }) : aliasName = _validateAliasName(aliasName) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'Alias id must not be empty.');
    }
    if (employeeId.trim().isEmpty) {
      throw ArgumentError.value(
        employeeId,
        'employeeId',
        'Alias employeeId must not be empty.',
      );
    }
  }

  static String _validateAliasName(String raw) {
    final normalized = normalizeDisplayName(raw);
    if (normalized.isEmpty) {
      throw ArgumentError.value(
        raw,
        'aliasName',
        'Alias name must not be empty.',
      );
    }
    return normalized;
  }

  /// Identifier of this alias entry.
  final String id;

  /// Identifier of the target [Employee].
  final String employeeId;

  /// Normalized alternate display spelling.
  final String aliasName;

  /// Deterministic matching key derived from [aliasName] via [buildNameKey].
  String get aliasKey => buildNameKey(aliasName);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EmployeeAlias &&
          id == other.id &&
          employeeId == other.employeeId &&
          aliasName == other.aliasName);

  @override
  int get hashCode => Object.hash(id, employeeId, aliasName);

  @override
  String toString() =>
      'EmployeeAlias(id: $id, employeeId: $employeeId, aliasName: $aliasName)';
}

/// Immutable point-in-time snapshot of roster [employees] and [aliases].
final class RosterSnapshot {
  /// Creates an immutable [RosterSnapshot] wrapping [employees] and [aliases].
  RosterSnapshot({
    List<Employee> employees = const <Employee>[],
    List<EmployeeAlias> aliases = const <EmployeeAlias>[],
  }) : employees = List<Employee>.unmodifiable(employees),
       aliases = List<EmployeeAlias>.unmodifiable(aliases);

  /// Unmodifiable list of roster employees.
  final List<Employee> employees;

  /// Unmodifiable list of confirmed employee name aliases.
  final List<EmployeeAlias> aliases;
}
