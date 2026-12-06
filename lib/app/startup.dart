import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:rating_core/rating_core.dart';
import 'package:sqlite3/sqlite3.dart' show SqliteException;

import '../application/ports/actor.dart';
import '../application/ports/app_failure.dart';
import '../application/ports/clock.dart';
import '../application/ports/profile_repository.dart';
import '../application/ports/settings_repository.dart';
import '../data/audit/audit_log_service.dart';
import '../data/clock/system_clock.dart';
import '../data/db/app_database.dart';
import '../data/db/db_failure.dart';
import '../data/db/db_integrity_checker.dart';
import '../data/repositories/drift_profile_repository.dart';
import '../data/repositories/drift_roster_repository.dart';
import '../data/repositories/drift_settings_repository.dart';
import '../data/seed/mock_roster_seed.dart';

/// Why the app could not start. The app then shows only an error screen
/// (never a half-working app).
enum StartupFailureCode {
  /// The private data folder could not be resolved or created.
  dataFolderUnavailable,

  /// The database file could not be opened or set up.
  databaseOpenFailed,

  /// The database file is damaged (`PRAGMA integrity_check`, not a database).
  databaseCorrupt,

  /// A required trigger or index is missing or altered.
  triggersInvalid,

  /// The audit hash chain or its tail anchor does not verify.
  auditChainBroken,

  /// A stored setting cannot be read.
  settingsInvalid,

  /// The default parser profile could not be ensured.
  profileSetupFailed,

  /// The debug mock roster could not be inserted (nothing was kept).
  mockSeedFailed,
}

/// Typed startup failure; [detailCode] holds codes only (A-013).
final class StartupFailure extends AppFailure {
  /// Creates a [StartupFailure].
  const StartupFailure({required this.code, super.detailCode, super.cause});

  /// Failure category.
  final StartupFailureCode code;

  /// `code/detailCode`, shown on the error screen for support.
  String get displayCode =>
      detailCode == null ? code.name : '${code.name}/$detailCode';

  @override
  String toString() =>
      'StartupFailure(code: ${code.name}, detailCode: $detailCode)';
}

/// Everything a successful start hands to the app.
final class StartedApp {
  /// Creates a [StartedApp].
  const StartedApp({
    required this.db,
    required this.dataDir,
    required this.settings,
    required this.activeProfile,
  });

  /// The open, verified database.
  final AppDatabase db;

  /// The private data folder.
  final String dataDir;

  /// Settings as loaded at startup.
  final AppSettings settings;

  /// The active parser profile.
  final ParserProfileRecord activeProfile;
}

/// Name of the private data folder (A-002, D-036).
const String dataFolderName = 'FinSoftRating';

/// Resolves the private data folder `%LOCALAPPDATA%\FinSoftRating` and
/// creates it. [localAppDir] defaults to path_provider's per-user local
/// application data folder, which is `%LOCALAPPDATA%\<ProductName>`;
/// `windows/runner/Runner.rc` sets ProductName to `FinSoftRating` and no
/// CompanyName (D-036). Any other folder name fails closed, so a changed
/// runner can never move the data silently.
Future<Result<String, StartupFailure>> resolveDataDir({
  Future<Directory> Function() localAppDir = getApplicationCacheDirectory,
}) async {
  try {
    final dir = await localAppDir();
    if (p.basename(dir.path) != dataFolderName) {
      return const Err(
        StartupFailure(
          code: StartupFailureCode.dataFolderUnavailable,
          detailCode: 'unexpected_folder_name',
        ),
      );
    }
    await dir.create(recursive: true);
    return Ok(dir.path);
  } on Object catch (e) {
    return Err(
      StartupFailure(
        code: StartupFailureCode.dataFolderUnavailable,
        detailCode: e.runtimeType.toString(),
        cause: e,
      ),
    );
  }
}

/// Opens and verifies the database, then prepares first-run data:
/// 1. create the data folder;
/// 2. open the database (Drift's `beforeOpen` runs the integrity check,
///    engine pragmas and trigger check);
/// 3. run [DbIntegrityChecker] again explicitly, then verify the whole audit
///    hash chain and its tail anchor;
/// 4. load settings;
/// 5. ensure the default parser profile;
/// 6. only when [seedMockRoster] is true (debug builds) and the roster is
///    empty, insert the 12 mock employees in one transaction.
/// On any failure the database is closed and nothing half-done is kept.
final class AppStartup {
  /// Creates an [AppStartup].
  const AppStartup({
    required this.dataDir,
    required this.seedMockRoster,
    this.clock = const SystemClock(),
    this.appVersion = '1.0.0+1',
  });

  /// Database file name inside the data folder.
  static const String dbFileName = 'finsoft_rating.db';

  /// Actor for startup work (profile creation, mock seed).
  static const Actor systemActor = Actor(id: 'system', role: 'system');

  /// The single local manager using the app (A-001: no PIN, one user).
  static const Actor managerActor = Actor(id: 'local-manager', role: 'manager');

  /// Private data folder.
  final String dataDir;

  /// Whether to insert the mock roster into an empty roster (debug only).
  final bool seedMockRoster;

  /// Clock for repositories.
  final Clock clock;

  /// Version written to `app_meta` when the database is created.
  final String appVersion;

  /// Runs the startup sequence.
  Future<Result<StartedApp, StartupFailure>> run() async {
    try {
      await Directory(dataDir).create(recursive: true);
    } on FileSystemException catch (e) {
      return Err(
        StartupFailure(
          code: StartupFailureCode.dataFolderUnavailable,
          detailCode: 'os_${e.osError?.errorCode ?? 'unknown'}',
          cause: e,
        ),
      );
    }

    final db = AppDatabase.openFile(
      File(p.join(dataDir, dbFileName)),
      appVersion: appVersion,
      nowUtc: clock.nowUtc,
    );
    Result<StartedApp, StartupFailure> result;
    try {
      result = await _prepare(db);
    } on Object catch (e) {
      result = Err(_classify(e));
    }
    if (result case Err(:final error)) {
      try {
        await db.close();
      } on Object catch (closeError) {
        // Keep the first failure; note the close error by type only.
        return Err(
          StartupFailure(
            code: error.code,
            detailCode:
                '${error.detailCode ?? error.code.name}'
                '+close_${closeError.runtimeType}',
            cause: error.cause,
          ),
        );
      }
    }
    return result;
  }

  Future<Result<StartedApp, StartupFailure>> _prepare(AppDatabase db) async {
    // The first query opens the file and runs beforeOpen.
    await db.customSelect('SELECT 1;').get();

    if (await DbIntegrityChecker.checkDatabase(db) case Err(:final error)) {
      return Err(_classify(error));
    }
    if (await DbIntegrityChecker.verifyTriggersPresent(db) case Err(
      :final error,
    )) {
      return Err(_classify(error));
    }
    final audit = AuditLogService(db, nowUtc: clock.nowUtc);
    final chain = await audit.verifyChain();
    if (!chain.isValid || !chain.tailAnchorMatched) {
      return Err(
        StartupFailure(
          code: StartupFailureCode.auditChainBroken,
          detailCode: 'seq_${chain.brokenAtSeq ?? 'tail'}',
        ),
      );
    }

    final AppSettings settings;
    switch (await DriftSettingsRepository(db, audit, clock).load()) {
      case Ok(:final value):
        settings = value;
      case Err(:final error):
        return Err(
          StartupFailure(
            code: StartupFailureCode.settingsInvalid,
            detailCode: error.detailCode,
            cause: error,
          ),
        );
    }

    final ParserProfileRecord profile;
    switch (await DriftProfileRepository(
      db,
      audit,
      clock,
    ).ensureDefaultProfileExists(systemActor)) {
      case Ok(:final value):
        profile = value;
      case Err(:final error):
        return Err(
          StartupFailure(
            code: StartupFailureCode.profileSetupFailed,
            detailCode: _failureCode(error),
            cause: error,
          ),
        );
    }

    if (seedMockRoster) {
      final seeded = await _seedMockRoster(db, audit);
      if (seeded case Err(:final error)) return Err(error);
    }

    return Ok(
      StartedApp(
        db: db,
        dataDir: dataDir,
        settings: settings,
        activeProfile: profile,
      ),
    );
  }

  Future<Result<void, StartupFailure>> _seedMockRoster(
    AppDatabase db,
    AuditLogService audit,
  ) async {
    final roster = DriftRosterRepository(db, audit, clock);
    final any = await (db.select(db.employees)..limit(1)).getSingleOrNull();
    if (any != null) return const Ok(null);
    try {
      // One transaction: a failure part-way rolls every insert back.
      await db.transaction(() async {
        for (final name in mockRosterNames) {
          final created = await roster.createEmployee(
            fullName: name,
            actor: systemActor,
          );
          if (created case Err(:final error)) throw _SeedAborted(error);
        }
      });
      return const Ok(null);
    } on _SeedAborted catch (e) {
      return Err(
        StartupFailure(
          code: StartupFailureCode.mockSeedFailed,
          detailCode: _failureCode(e.failure),
          cause: e.failure,
        ),
      );
    }
  }

  static String? _failureCode(AppFailure failure) => switch (failure) {
    RosterFailure(:final code) => code.name,
    ProfileFailure(:final code) => code.name,
    _ => failure.detailCode,
  };

  static StartupFailure _classify(Object e) => switch (e) {
    StartupFailure() => e,
    DbFailure(code: DbFailureCode.corruptDatabase) => StartupFailure(
      code: StartupFailureCode.databaseCorrupt,
      detailCode: e.detailCode,
      cause: e,
    ),
    DbFailure(operation: 'verify_triggers') => StartupFailure(
      code: StartupFailureCode.triggersInvalid,
      detailCode: e.detailCode,
      cause: e,
    ),
    DbFailure() => StartupFailure(
      code: StartupFailureCode.databaseOpenFailed,
      detailCode: e.detailCode ?? e.code.name,
      cause: e,
    ),
    // SQLITE_CORRUPT (11) and SQLITE_NOTADB (26): not a usable database.
    SqliteException(:final resultCode)
        when resultCode == 11 || resultCode == 26 =>
      StartupFailure(
        code: StartupFailureCode.databaseCorrupt,
        detailCode: 'sqlite_${e.extendedResultCode}',
        cause: e,
      ),
    SqliteException() => StartupFailure(
      code: StartupFailureCode.databaseOpenFailed,
      detailCode: 'sqlite_${e.extendedResultCode}',
      cause: e,
    ),
    _ => StartupFailure(
      code: StartupFailureCode.databaseOpenFailed,
      detailCode: e.runtimeType.toString(),
      cause: e,
    ),
  };
}

final class _SeedAborted implements Exception {
  const _SeedAborted(this.failure);
  final AppFailure failure;
}
