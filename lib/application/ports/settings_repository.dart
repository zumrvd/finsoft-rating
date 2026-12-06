import 'package:rating_core/rating_core.dart';

import 'actor.dart';
import 'app_failure.dart';

/// Known application settings. Status words are not here: they live only in
/// the parser profile (A-007). No auto-lock (A-001) and no archive
/// retention (A-006).
enum SettingKey {
  /// Per-row ceiling in minor units (`int >= 0`).
  perRowCeilingMinor,

  /// Tie-breaker mode (`TieBreakerMode` name).
  tieBreakerMode,

  /// File total row scope (`FileTotalScope` name, A-009).
  fileTotalScope,

  /// Currency symbol shown at UI/export edges (A-008).
  currencySymbol,

  /// Export folder (`String` path or `null`).
  exportDir,

  /// Archive folder (`String` path or `null`).
  archiveDir,

  /// Primary backup folder (`String` path or `null`).
  backupDir,

  /// Secondary backup folder (`String` path or `null`).
  secondaryBackupDir,

  /// Whether zero amounts need confirmation (`bool`).
  flagZeroAmounts;

  /// Looks up a key by its stored name; `null` when unknown.
  static SettingKey? tryParse(String name) {
    for (final key in values) {
      if (key.name == name) return key;
    }
    return null;
  }
}

/// Typed snapshot of all settings, with defaults for unset keys.
final class AppSettings {
  /// Creates an [AppSettings] snapshot.
  const AppSettings({
    this.perRowCeilingMinor = RatingSettings.defaultPerRowCeilingMinorUnits,
    this.tieBreakerMode = TieBreakerMode.azerbaijaniAlphabetThenId,
    this.fileTotalScope = FileTotalScope.approvedPlusUserExcluded,
    this.currencySymbol = defaultCurrencySymbol,
    this.exportDir,
    this.archiveDir,
    this.backupDir,
    this.secondaryBackupDir,
    this.flagZeroAmounts = true,
  });

  /// Default currency symbol (Azerbaijani manat, A-008).
  static const String defaultCurrencySymbol = '₼';

  /// Per-row ceiling in minor units.
  final int perRowCeilingMinor;

  /// Tie-breaker mode.
  final TieBreakerMode tieBreakerMode;

  /// File total row scope.
  final FileTotalScope fileTotalScope;

  /// Currency symbol.
  final String currencySymbol;

  /// Export folder, if chosen.
  final String? exportDir;

  /// Archive folder, if chosen.
  final String? archiveDir;

  /// Primary backup folder, if chosen.
  final String? backupDir;

  /// Secondary backup folder, if chosen.
  final String? secondaryBackupDir;

  /// Whether zero amounts need confirmation.
  final bool flagZeroAmounts;
}

/// Persistence port for typed application settings.
abstract interface class SettingsRepository {
  /// Loads all settings; unset keys use defaults. Fails closed with
  /// `invalidValue` (detail = key) on an unreadable stored value and with
  /// `unknownKey` on an unknown stored key.
  Future<Result<AppSettings, AppFailure>> load();

  /// Validates and stores [value] for [key] (`null` resets to the default,
  /// except `currencySymbol`, which must always be a non-blank symbol),
  /// with a `settings_updated` audit entry carrying the key name only.
  Future<Result<AppSettings, AppFailure>> setValue({
    required String key,
    required Object? value,
    required Actor actor,
  });
}
