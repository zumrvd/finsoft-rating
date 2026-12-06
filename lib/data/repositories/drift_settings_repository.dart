import 'dart:convert';

import 'package:rating_core/rating_core.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../application/ports/actor.dart';
import '../../application/ports/app_failure.dart';
import '../../application/ports/clock.dart';
import '../../application/ports/settings_repository.dart';
import '../audit/audit_log_service.dart';
import '../db/app_database.dart';
import '../db/db_failure.dart';

/// Drift-backed [SettingsRepository] over the `settings` key-value table.
/// Values are stored as JSON and validated both on write and on load.
final class DriftSettingsRepository implements SettingsRepository {
  /// Creates a [DriftSettingsRepository].
  DriftSettingsRepository(this._db, this._audit, this._clock);

  /// Longest accepted currency symbol, in characters.
  static const int maxCurrencySymbolLength = 8;

  /// Longest accepted folder path, in characters (Windows extended limit).
  static const int maxPathLength = 32767;

  static const List<String> _formulaPrefixes = ['=', '+', '-', '@'];

  final AppDatabase _db;
  final AuditLogService _audit;
  final Clock _clock;

  @override
  Future<Result<AppSettings, AppFailure>> load() => _guard(() async {
    final rows = await _db.select(_db.settings).get();
    return _build(rows);
  });

  @override
  Future<Result<AppSettings, AppFailure>> setValue({
    required String key,
    required Object? value,
    required Actor actor,
  }) {
    final settingKey = SettingKey.tryParse(key);
    if (settingKey == null) {
      return Future.value(
        Err(
          SettingsFailure(
            code: SettingsFailureCode.unknownKey,
            detailCode: key,
          ),
        ),
      );
    }
    final Object? normalized;
    switch (_validate(settingKey, value)) {
      case Err(:final error):
        return Future.value(Err(error));
      case Ok(:final value):
        normalized = value;
    }

    return _guard(
      () => _db.transaction(() async {
        if (normalized == null) {
          await (_db.delete(
            _db.settings,
          )..where((t) => t.key.equals(settingKey.name))).go();
        } else {
          await _db
              .into(_db.settings)
              .insertOnConflictUpdate(
                SettingsCompanion.insert(
                  key: settingKey.name,
                  valueJson: jsonEncode(normalized),
                  updatedAt: _clock.nowUtc().toUtc().toIso8601String(),
                ),
              );
        }
        // Key name only: values can be paths or amounts.
        await _audit.append(
          actorId: actor.id,
          actorRole: actor.role,
          actionCode: 'settings_updated',
          entityType: 'settings',
          entityId: settingKey.name,
          metadata: <String, Object?>{'reset_to_default': normalized == null},
        );
        return _build(await _db.select(_db.settings).get());
      }),
    );
  }

  /// Returns the value to store (`null` = delete the row, i.e. default).
  static Result<Object?, SettingsFailure> _validate(
    SettingKey key,
    Object? value,
  ) {
    Err<Object?, SettingsFailure> invalid() => Err(
      SettingsFailure(
        code: SettingsFailureCode.invalidValue,
        detailCode: key.name,
      ),
    );

    switch (key) {
      case SettingKey.perRowCeilingMinor:
        if (value == null) return const Ok(null);
        return value is int && value >= 0 ? Ok(value) : invalid();
      case SettingKey.tieBreakerMode:
        if (value == null) return const Ok(null);
        return value is String &&
                TieBreakerMode.values.any((m) => m.name == value)
            ? Ok(value)
            : invalid();
      case SettingKey.fileTotalScope:
        if (value == null) return const Ok(null);
        return value is String &&
                FileTotalScope.values.any((m) => m.name == value)
            ? Ok(value)
            : invalid();
      case SettingKey.currencySymbol:
        // The symbol is always shown, so it cannot be blank or reset to none.
        if (value is! String) return invalid();
        final trimmed = value.trim();
        if (trimmed.isEmpty ||
            trimmed.length > maxCurrencySymbolLength ||
            _hasControlChars(trimmed) ||
            _formulaPrefixes.any(trimmed.startsWith)) {
          return invalid();
        }
        return Ok(trimmed);
      case SettingKey.exportDir:
      case SettingKey.archiveDir:
      case SettingKey.backupDir:
      case SettingKey.secondaryBackupDir:
        if (value == null) return const Ok(null);
        if (value is! String) return invalid();
        final trimmed = value.trim();
        if (trimmed.isEmpty ||
            trimmed.length > maxPathLength ||
            _hasControlChars(trimmed)) {
          return invalid();
        }
        return Ok(trimmed);
      case SettingKey.flagZeroAmounts:
        if (value == null) return const Ok(null);
        return value is bool ? Ok(value) : invalid();
    }
  }

  static bool _hasControlChars(String s) =>
      s.codeUnits.any((c) => c < 0x20 || c == 0x7F);

  /// Builds a snapshot; any unknown key or invalid stored value fails closed.
  static Result<AppSettings, AppFailure> _build(List<SettingRow> rows) {
    final values = <SettingKey, Object?>{};
    for (final row in rows) {
      final key = SettingKey.tryParse(row.key);
      if (key == null) {
        return Err(
          SettingsFailure(
            code: SettingsFailureCode.unknownKey,
            detailCode: row.key,
          ),
        );
      }
      final Object? decoded;
      try {
        decoded = jsonDecode(row.valueJson);
      } on FormatException {
        return Err(
          SettingsFailure(
            code: SettingsFailureCode.invalidValue,
            detailCode: key.name,
          ),
        );
      }
      final checked = _validate(key, decoded);
      switch (checked) {
        case Err(:final error):
          return Err(error);
        case Ok(:final value):
          // A stored row must never decode to "unset".
          if (value == null) {
            return Err(
              SettingsFailure(
                code: SettingsFailureCode.invalidValue,
                detailCode: key.name,
              ),
            );
          }
          values[key] = value;
      }
    }

    T? get<T>(SettingKey k) => values[k] as T?;
    const defaults = AppSettings();
    return Ok(
      AppSettings(
        perRowCeilingMinor:
            get<int>(SettingKey.perRowCeilingMinor) ??
            defaults.perRowCeilingMinor,
        tieBreakerMode: TieBreakerMode.values.byName(
          get<String>(SettingKey.tieBreakerMode) ??
              defaults.tieBreakerMode.name,
        ),
        fileTotalScope: FileTotalScope.values.byName(
          get<String>(SettingKey.fileTotalScope) ??
              defaults.fileTotalScope.name,
        ),
        currencySymbol:
            get<String>(SettingKey.currencySymbol) ?? defaults.currencySymbol,
        exportDir: get<String>(SettingKey.exportDir),
        archiveDir: get<String>(SettingKey.archiveDir),
        backupDir: get<String>(SettingKey.backupDir),
        secondaryBackupDir: get<String>(SettingKey.secondaryBackupDir),
        flagZeroAmounts:
            get<bool>(SettingKey.flagZeroAmounts) ?? defaults.flagZeroAmounts,
      ),
    );
  }

  static Future<Result<T, AppFailure>> _guard<T>(
    Future<Result<T, AppFailure>> Function() body,
  ) async {
    try {
      return await body();
    } on SqliteException catch (e) {
      return Err(
        SettingsFailure(
          code: SettingsFailureCode.databaseError,
          detailCode: 'sqlite_${e.extendedResultCode}',
          cause: e,
        ),
      );
    } on DbFailure catch (e) {
      return Err(
        SettingsFailure(
          code: SettingsFailureCode.databaseError,
          detailCode: e.detailCode,
          cause: e,
        ),
      );
    }
  }
}
