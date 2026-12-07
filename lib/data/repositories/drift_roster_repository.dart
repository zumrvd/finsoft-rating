import 'package:drift/drift.dart';
import 'package:rating_core/rating_core.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:uuid/uuid.dart';

import '../../application/ports/actor.dart';
import '../../application/ports/app_failure.dart';
import '../../application/ports/clock.dart';
import '../../application/ports/roster_repository.dart';
import '../audit/audit_log_service.dart';
import '../db/app_database.dart';
import '../db/db_failure.dart';

/// Drift-backed implementation of [RosterRepository] with formula-injection
/// guards, duplicate `nameKey` protection, soft-only deactivation, and atomic
/// audit logging.
final class DriftRosterRepository implements RosterRepository {
  /// Creates a [DriftRosterRepository].
  DriftRosterRepository(
    this._db,
    this._auditLog,
    this._clock, {
    String Function()? nextId,
  }) : _nextId = nextId ?? _defaultNextId;

  static const Uuid _uuid = Uuid();
  static const List<String> _formulaPrefixes = ['=', '+', '-', '@'];

  final AppDatabase _db;
  final AuditLogService _auditLog;
  final Clock _clock;
  final String Function() _nextId;

  static String _defaultNextId() => _uuid.v4();

  @override
  Future<Result<RosterSnapshot, AppFailure>> loadRosterSnapshot() async {
    try {
      final employeeRows = await _db.select(_db.employees).get();
      final employees = employeeRows.map(_toDomainEmployee).toList();
      return Ok(RosterSnapshot(employees: employees));
    } on SqliteException catch (e) {
      return Err(
        RosterFailure(
          code: RosterFailureCode.databaseError,
          detailCode: 'sqlite_${e.extendedResultCode}',
          cause: e,
        ),
      );
    } on DbFailure catch (e) {
      return Err(
        RosterFailure(
          code: RosterFailureCode.databaseError,
          detailCode: e.detailCode,
          cause: e,
        ),
      );
    }
  }

  @override
  Future<Result<List<Employee>, AppFailure>> listEmployees({
    bool includeInactive = true,
  }) async {
    try {
      final query = _db.select(_db.employees)
        ..orderBy([(t) => OrderingTerm.asc(t.fullName)]);
      if (!includeInactive) {
        query.where((t) => t.isActive.equals(1));
      }
      final rows = await query.get();
      return Ok(rows.map(_toDomainEmployee).toList());
    } on SqliteException catch (e) {
      return Err(
        RosterFailure(
          code: RosterFailureCode.databaseError,
          detailCode: 'sqlite_${e.extendedResultCode}',
          cause: e,
        ),
      );
    } on DbFailure catch (e) {
      return Err(
        RosterFailure(
          code: RosterFailureCode.databaseError,
          detailCode: e.detailCode,
          cause: e,
        ),
      );
    }
  }

  @override
  Future<Result<Employee, AppFailure>> createEmployee({
    required String fullName,
    String? externalId,
    required Actor actor,
  }) async {
    final nameCheck = _validateSafeName(fullName);
    switch (nameCheck) {
      case Err(:final error):
        return Err(error);
      case Ok(:final value):
        final normalized = value;
        final nameKey = buildNameKey(normalized);
        final String? trimmedExternalId;
        switch (_normalizeExternalId(externalId)) {
          case Err(:final error):
            return Err(error);
          case Ok(:final value):
            trimmedExternalId = value;
        }

        try {
          return await _db.transaction(() async {
            final collision = await _findCollision(
              employeeId: null,
              nameKey: nameKey,
              externalId: trimmedExternalId,
              checkActiveUniqueness: true,
            );
            if (collision != null) {
              return Err(RosterFailure(code: collision));
            }

            final id = _nextId();
            final nowIso = _clock.nowUtc().toUtc().toIso8601String();
            final inserted = await _db
                .into(_db.employees)
                .insertReturning(
                  EmployeesCompanion.insert(
                    id: id,
                    fullName: normalized,
                    nameKey: nameKey,
                    externalId: Value(trimmedExternalId),
                    isActive: 1,
                    createdAt: nowIso,
                    updatedAt: nowIso,
                  ),
                );

            await _auditLog.append(
              actorId: actor.id,
              actorRole: actor.role,
              actionCode: 'employee_created',
              entityType: 'employee',
              entityId: id,
              metadata: <String, Object?>{
                'has_external_id': trimmedExternalId != null,
              },
            );

            return Ok(_toDomainEmployee(inserted));
          });
        } on SqliteException catch (e) {
          return Err(
            RosterFailure(
              code: RosterFailureCode.databaseError,
              detailCode: 'sqlite_${e.extendedResultCode}',
              cause: e,
            ),
          );
        } on DbFailure catch (e) {
          return Err(
            RosterFailure(
              code: RosterFailureCode.databaseError,
              detailCode: e.detailCode,
              cause: e,
            ),
          );
        }
    }
  }

  @override
  Future<Result<Employee, AppFailure>> updateEmployee({
    required String employeeId,
    required String fullName,
    String? externalId,
    required Actor actor,
  }) async {
    final nameCheck = _validateSafeName(fullName);
    switch (nameCheck) {
      case Err(:final error):
        return Err(error);
      case Ok(:final value):
        final normalized = value;
        final nameKey = buildNameKey(normalized);
        final String? trimmedExternalId;
        switch (_normalizeExternalId(externalId)) {
          case Err(:final error):
            return Err(error);
          case Ok(:final value):
            trimmedExternalId = value;
        }

        try {
          return await _db.transaction(() async {
            final existing = await (_db.select(
              _db.employees,
            )..where((t) => t.id.equals(employeeId))).getSingleOrNull();
            if (existing == null) {
              return const Err(
                RosterFailure(code: RosterFailureCode.employeeNotFound),
              );
            }

            // Inactive employees are re-checked for active uniqueness on
            // reactivation; external IDs are checked regardless.
            final collision = await _findCollision(
              employeeId: employeeId,
              nameKey: nameKey,
              externalId: trimmedExternalId,
              checkActiveUniqueness: existing.isActive == 1,
            );
            if (collision != null) {
              return Err(RosterFailure(code: collision));
            }

            final nowIso = _clock.nowUtc().toUtc().toIso8601String();
            await (_db.update(
              _db.employees,
            )..where((t) => t.id.equals(employeeId))).write(
              EmployeesCompanion(
                fullName: Value(normalized),
                nameKey: Value(nameKey),
                externalId: Value(trimmedExternalId),
                updatedAt: Value(nowIso),
              ),
            );

            final updated = await (_db.select(
              _db.employees,
            )..where((t) => t.id.equals(employeeId))).getSingle();

            await _auditLog.append(
              actorId: actor.id,
              actorRole: actor.role,
              actionCode: 'employee_updated',
              entityType: 'employee',
              entityId: employeeId,
              metadata: <String, Object?>{
                'has_external_id': trimmedExternalId != null,
                'is_active': updated.isActive == 1,
              },
            );

            return Ok(_toDomainEmployee(updated));
          });
        } on SqliteException catch (e) {
          return Err(
            RosterFailure(
              code: RosterFailureCode.databaseError,
              detailCode: 'sqlite_${e.extendedResultCode}',
              cause: e,
            ),
          );
        } on DbFailure catch (e) {
          return Err(
            RosterFailure(
              code: RosterFailureCode.databaseError,
              detailCode: e.detailCode,
              cause: e,
            ),
          );
        }
    }
  }

  @override
  Future<Result<Employee, AppFailure>> setEmployeeActive({
    required String employeeId,
    required bool isActive,
    required Actor actor,
  }) async {
    try {
      return await _db.transaction(() async {
        final existing = await (_db.select(
          _db.employees,
        )..where((t) => t.id.equals(employeeId))).getSingleOrNull();
        if (existing == null) {
          return const Err(
            RosterFailure(code: RosterFailureCode.employeeNotFound),
          );
        }

        if (isActive) {
          final collision = await _findCollision(
            employeeId: employeeId,
            nameKey: existing.nameKey,
            externalId: existing.externalId,
            checkActiveUniqueness: true,
          );
          if (collision != null) {
            return Err(RosterFailure(code: collision));
          }
        }

        final nowIso = _clock.nowUtc().toUtc().toIso8601String();
        await (_db.update(
          _db.employees,
        )..where((t) => t.id.equals(employeeId))).write(
          EmployeesCompanion(
            isActive: Value(isActive ? 1 : 0),
            updatedAt: Value(nowIso),
          ),
        );

        final updated = await (_db.select(
          _db.employees,
        )..where((t) => t.id.equals(employeeId))).getSingle();

        await _auditLog.append(
          actorId: actor.id,
          actorRole: actor.role,
          actionCode: isActive
              ? 'employee_reactivated'
              : 'employee_deactivated',
          entityType: 'employee',
          entityId: employeeId,
          metadata: <String, Object?>{'is_active': isActive},
        );

        return Ok(_toDomainEmployee(updated));
      });
    } on SqliteException catch (e) {
      return Err(
        RosterFailure(
          code: RosterFailureCode.databaseError,
          detailCode: 'sqlite_${e.extendedResultCode}',
          cause: e,
        ),
      );
    } on DbFailure catch (e) {
      return Err(
        RosterFailure(
          code: RosterFailureCode.databaseError,
          detailCode: e.detailCode,
          cause: e,
        ),
      );
    }
  }

  static Result<String, RosterFailure> _validateSafeName(String raw) {
    final trimmedRaw = raw.trimLeft();
    if (_startsWithFormulaPrefix(trimmedRaw)) {
      return const Err(
        RosterFailure(code: RosterFailureCode.formulaInjectionPrefix),
      );
    }

    final normalized = normalizeDisplayName(raw);
    if (normalized.isEmpty) {
      return const Err(RosterFailure(code: RosterFailureCode.emptyName));
    }
    if (_startsWithFormulaPrefix(normalized)) {
      return const Err(
        RosterFailure(code: RosterFailureCode.formulaInjectionPrefix),
      );
    }
    if (isDisplayNameTooLong(normalized)) {
      return const Err(RosterFailure(code: RosterFailureCode.nameTooLong));
    }
    // A-020: `ad. soyad` in lower-case English letters, checked after outer
    // and double spaces are cleaned. Letters are never changed for the user.
    if (!isValidRosterName(normalized)) {
      return const Err(
        RosterFailure(code: RosterFailureCode.invalidNameFormat),
      );
    }
    return Ok(normalized);
  }

  static bool _startsWithFormulaPrefix(String value) {
    for (final prefix in _formulaPrefixes) {
      if (value.startsWith(prefix)) {
        return true;
      }
    }
    return false;
  }

  /// Trims [externalId] (blank becomes null) and screens formula prefixes,
  /// because external IDs are exported as text cells too.
  static Result<String?, RosterFailure> _normalizeExternalId(
    String? externalId,
  ) {
    if (externalId == null) {
      return const Ok(null);
    }
    final trimmed = externalId.trim();
    if (trimmed.isEmpty) {
      return const Ok(null);
    }
    if (_startsWithFormulaPrefix(trimmed)) {
      return const Err(
        RosterFailure(code: RosterFailureCode.formulaInjectionPrefix),
      );
    }
    return Ok(trimmed);
  }

  /// Returns the first roster collision for an employee (null [employeeId]
  /// for a new one) taking [nameKey] and [externalId], or null if none.
  ///
  /// Name-key uniqueness among active employees is checked
  /// when [checkActiveUniqueness] is true; external IDs are always unique.
  Future<RosterFailureCode?> _findCollision({
    required String? employeeId,
    required String nameKey,
    required String? externalId,
    required bool checkActiveUniqueness,
  }) async {
    if (checkActiveUniqueness) {
      final nameQuery = _db.select(_db.employees)
        ..where((t) => t.nameKey.equals(nameKey) & t.isActive.equals(1));
      if (employeeId != null) {
        nameQuery.where((t) => t.id.equals(employeeId).not());
      }
      if ((await nameQuery.get()).isNotEmpty) {
        return RosterFailureCode.duplicateActiveName;
      }
    }

    // External IDs are unique across all employees, active or not (S16A).
    if (externalId != null) {
      final idQuery = _db.select(_db.employees)
        ..where((t) => t.externalId.equals(externalId));
      if (employeeId != null) {
        idQuery.where((t) => t.id.equals(employeeId).not());
      }
      if ((await idQuery.get()).isNotEmpty) {
        return RosterFailureCode.duplicateExternalId;
      }
    }
    return null;
  }

  static Employee _toDomainEmployee(EmployeeRow row) => Employee(
    id: row.id,
    fullName: row.fullName,
    externalId: row.externalId,
    isActive: row.isActive == 1,
  );
}
