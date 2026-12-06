import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:rating_core/rating_core.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:uuid/uuid.dart';

import '../../application/ports/actor.dart';
import '../../application/ports/app_failure.dart';
import '../../application/ports/clock.dart';
import '../../application/ports/profile_repository.dart';
import '../audit/audit_log_service.dart';
import '../db/app_database.dart';
import '../db/db_failure.dart';

/// Drift-backed [ProfileRepository]: every edit appends a new version row;
/// existing rows only ever change their `is_active` flag.
final class DriftProfileRepository implements ProfileRepository {
  /// Creates a [DriftProfileRepository].
  DriftProfileRepository(
    this._db,
    this._audit,
    this._clock, {
    String Function()? nextId,
  }) : _nextId = nextId ?? _uuid.v4;

  static const Uuid _uuid = Uuid();

  /// Name of the built-in profile created on first start.
  static const String defaultProfileName = 'default';

  /// Built-in profile configuration. Status words are the mock `approved` /
  /// `cancelled` (A-007): no Azerbaijani words are invented, so a real export
  /// stops on `unknownStatus` until the manager adds its real words.
  static const Map<String, Object?> defaultConfig = <String, Object?>{
    'configVersion': 1,
    'approvedStatuses': <String>['approved'],
    'excludedStatuses': <String>['cancelled'],
  };

  final AppDatabase _db;
  final AuditLogService _audit;
  final Clock _clock;
  final String Function() _nextId;

  @override
  Future<Result<ParserProfileRecord, AppFailure>> getActiveProfile() =>
      _guard(() async {
        final row = await (_db.select(
          _db.parserProfiles,
        )..where((t) => t.isActive.equals(1))).getSingleOrNull();
        if (row == null) {
          return const Err(
            ProfileFailure(code: ProfileFailureCode.noActiveProfile),
          );
        }
        return Ok(_toRecord(row));
      });

  @override
  Future<Result<ParserProfileRecord, AppFailure>> getProfileById(String id) =>
      _guard(() async {
        final row = await (_db.select(
          _db.parserProfiles,
        )..where((t) => t.id.equals(id))).getSingleOrNull();
        if (row == null) {
          return const Err(
            ProfileFailure(code: ProfileFailureCode.profileNotFound),
          );
        }
        return Ok(_toRecord(row));
      });

  @override
  Future<Result<List<ParserProfileRecord>, AppFailure>> listProfiles() =>
      _guard(() async {
        final rows = await (_db.select(
          _db.parserProfiles,
        )..orderBy([(t) => OrderingTerm.desc(t.versionNo)])).get();
        return Ok(rows.map(_toRecord).toList());
      });

  @override
  Future<Result<ParserProfileRecord, AppFailure>> saveNewProfileVersion({
    required String name,
    required String configJson,
    required Actor actor,
  }) {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      return Future.value(
        const Err(ProfileFailure(code: ProfileFailureCode.emptyName)),
      );
    }
    if (!_isJsonObject(configJson)) {
      return Future.value(
        const Err(ProfileFailure(code: ProfileFailureCode.invalidConfigJson)),
      );
    }
    return _guard(
      () => _db.transaction(
        () async => Ok(await _insertVersion(trimmedName, configJson, actor)),
      ),
    );
  }

  @override
  Future<Result<ParserProfileRecord, AppFailure>> ensureDefaultProfileExists(
    Actor actor,
  ) => _guard(
    () => _db.transaction(() async {
      final any = await (_db.select(
        _db.parserProfiles,
      )..limit(1)).getSingleOrNull();
      if (any == null) {
        return Ok(
          await _insertVersion(
            defaultProfileName,
            jsonEncode(defaultConfig),
            actor,
          ),
        );
      }
      final active = await (_db.select(
        _db.parserProfiles,
      )..where((t) => t.isActive.equals(1))).getSingleOrNull();
      if (active == null) {
        return const Err(
          ProfileFailure(code: ProfileFailureCode.noActiveProfile),
        );
      }
      return Ok(_toRecord(active));
    }),
  );

  /// Must run inside a transaction.
  Future<ParserProfileRecord> _insertVersion(
    String name,
    String configJson,
    Actor actor,
  ) async {
    final maxVersion = _db.parserProfiles.versionNo.max();
    final latest = await (_db.selectOnly(
      _db.parserProfiles,
    )..addColumns([maxVersion])).map((r) => r.read(maxVersion)).getSingle();
    final versionNo = (latest ?? 0) + 1;

    await (_db.update(_db.parserProfiles)..where((t) => t.isActive.equals(1)))
        .write(const ParserProfilesCompanion(isActive: Value(0)));

    final id = _nextId();
    final inserted = await _db
        .into(_db.parserProfiles)
        .insertReturning(
          ParserProfilesCompanion.insert(
            id: id,
            versionNo: versionNo,
            name: name,
            configJson: configJson,
            isActive: 1,
            createdAt: _clock.nowUtc().toUtc().toIso8601String(),
          ),
        );

    await _audit.append(
      actorId: actor.id,
      actorRole: actor.role,
      actionCode: 'parser_profile_version_saved',
      entityType: 'parser_profile',
      entityId: id,
      metadata: <String, Object?>{'version_no': versionNo},
    );
    return _toRecord(inserted);
  }

  static bool _isJsonObject(String text) {
    try {
      return jsonDecode(text) is Map<String, Object?>;
    } on FormatException {
      return false;
    }
  }

  static ParserProfileRecord _toRecord(ParserProfileRow row) =>
      ParserProfileRecord(
        id: row.id,
        versionNo: row.versionNo,
        name: row.name,
        configJson: row.configJson,
        isActive: row.isActive == 1,
        createdAt: DateTime.parse(row.createdAt).toUtc(),
      );

  static Future<Result<T, AppFailure>> _guard<T>(
    Future<Result<T, AppFailure>> Function() body,
  ) async {
    try {
      return await body();
    } on SqliteException catch (e) {
      return Err(
        ProfileFailure(
          code: ProfileFailureCode.databaseError,
          detailCode: 'sqlite_${e.extendedResultCode}',
          cause: e,
        ),
      );
    } on DbFailure catch (e) {
      return Err(
        ProfileFailure(
          code: ProfileFailureCode.databaseError,
          detailCode: e.detailCode,
          cause: e,
        ),
      );
    }
  }
}
