import 'package:rating_core/rating_core.dart';

import 'actor.dart';
import 'app_failure.dart';

/// Persistence port for employees and roster snapshots (no aliases, A-018).
abstract interface class RosterRepository {
  /// Loads all employees as a [RosterSnapshot] for `rating_core`.
  Future<Result<RosterSnapshot, AppFailure>> loadRosterSnapshot();

  /// Lists employees ordered by canonical name, optionally excluding inactive rows.
  Future<Result<List<Employee>, AppFailure>> listEmployees({
    bool includeInactive = true,
  });

  /// Creates an active employee after normalizing and validating [fullName]
  /// (`ad. soyad`, lower-case English letters, A-020).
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
}
