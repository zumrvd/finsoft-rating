import 'package:rating_core/rating_core.dart';

import 'actor.dart';
import 'app_failure.dart';

/// Persistence port for managing employees, aliases, and roster snapshots.
abstract interface class RosterRepository {
  /// Loads all employees and aliases as a [RosterSnapshot] for `rating_core`.
  Future<Result<RosterSnapshot, AppFailure>> loadRosterSnapshot();

  /// Lists employees ordered by canonical name, optionally excluding inactive rows.
  Future<Result<List<Employee>, AppFailure>> listEmployees({
    bool includeInactive = true,
  });

  /// Lists confirmed aliases, optionally filtered to a single [employeeId].
  Future<Result<List<EmployeeAlias>, AppFailure>> listAliases({
    String? employeeId,
  });

  /// Creates an active employee after normalizing and validating [fullName].
  Future<Result<Employee, AppFailure>> createEmployee({
    required String fullName,
    String? externalId,
    required Actor actor,
  });

  /// Updates an employee's [fullName] and optional [externalId].
  Future<Result<Employee, AppFailure>> updateEmployee({
    required String employeeId,
    required String fullName,
    String? externalId,
    required Actor actor,
  });

  /// Soft-deactivates (`isActive = false`) or reactivates (`isActive = true`) an employee.
  Future<Result<Employee, AppFailure>> setEmployeeActive({
    required String employeeId,
    required bool isActive,
    required Actor actor,
  });

  /// Adds a confirmed [aliasName] mapped to [employeeId].
  Future<Result<EmployeeAlias, AppFailure>> addAlias({
    required String employeeId,
    required String aliasName,
    required Actor actor,
  });

  /// Removes an alias by [aliasId].
  Future<Result<void, AppFailure>> removeAlias({
    required String aliasId,
    required Actor actor,
  });
}
