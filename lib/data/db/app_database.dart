import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:rating_core/rating_core.dart';

import 'db_failure.dart';
import 'db_integrity_checker.dart';
import 'db_pragmas.dart';
import 'schema_tables.dart';
import 'triggers.dart';

part 'app_database.g.dart';

/// Root Drift SQLite database for FinSoft Rating.
@DriftDatabase(
  tables: [
    AppMeta,
    Employees,
    EmployeeAliases,
    ParserProfiles,
    Runs,
    RunRows,
    RunIssues,
    AuditLog,
    Settings,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Creates an [AppDatabase] backed by the given [executor].
  AppDatabase(
    super.executor, {
    this.isInMemory = false,
    this.appVersion = '1.0.0+1',
    DateTime Function()? nowUtc,
  }) : _nowUtc = nowUtc ?? _defaultNowUtc;

  /// Opens an in-memory database for isolated tests.
  factory AppDatabase.inMemory({
    String appVersion = '1.0.0+1',
    DateTime Function()? nowUtc,
  }) {
    return AppDatabase(
      NativeDatabase.memory(),
      isInMemory: true,
      appVersion: appVersion,
      nowUtc: nowUtc,
    );
  }

  /// Opens a plain (unencrypted, A-002) file-backed database at [file].
  factory AppDatabase.openFile(
    File file, {
    String appVersion = '1.0.0+1',
    DateTime Function()? nowUtc,
  }) {
    return AppDatabase(
      NativeDatabase(file),
      isInMemory: false,
      appVersion: appVersion,
      nowUtc: nowUtc,
    );
  }

  /// Whether this instance is backed by an in-memory SQLite database.
  final bool isInMemory;

  /// Application version recorded in `app_meta` on creation.
  final String appVersion;

  final DateTime Function() _nowUtc;

  static DateTime _defaultNowUtc() => DateTime.now().toUtc();

  /// Schema version this build writes and accepts (`PRAGMA user_version`).
  static const int currentSchemaVersion = 1;

  @override
  int get schemaVersion => currentSchemaVersion;

  /// Runs the schema steps from [from] to [to]. Future v2+ migrations are
  /// dispatched here; a test subclass overrides it to observe ordering.
  Future<void> migrateSchema(Migrator m, int from, int to) async {}

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await DbTriggers.install(this);
      await into(appMeta).insert(
        AppMetaCompanion.insert(
          id: const Value(1),
          schemaVersion: schemaVersion,
          appVersion: appVersion,
          createdAt: _nowUtc().toUtc().toIso8601String(),
        ),
      );
    },
    onUpgrade: (m, from, to) async {
      // Drift runs migrations before beforeOpen: check integrity first so a
      // corrupt file is never migrated.
      final integrity = await DbIntegrityChecker.checkDatabase(this);
      if (integrity case Err(:final error)) {
        throw error;
      }
      if (from > to || from < 1) {
        throw DbFailure(
          code: DbFailureCode.migrationFailed,
          operation: 'on_upgrade',
          detailCode: 'unsupported_migration_${from}_to_$to',
        );
      }
      await migrateSchema(m, from, to);
    },
    beforeOpen: (details) async {
      // Startup integrity check first: a corrupt file must never be used.
      final integrity = await DbIntegrityChecker.checkDatabase(this);
      if (integrity case Err(:final error)) {
        throw error;
      }
      await DbPragmas.applyAndVerify(this, isInMemory: isInMemory);
      await DbTriggers.verifyInstalled(this);
    },
  );
}
