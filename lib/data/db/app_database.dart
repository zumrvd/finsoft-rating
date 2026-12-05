import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'db_failure.dart';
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

  /// Opens a file-backed database at [file], optionally applying SQLCipher [encryptionKey].
  factory AppDatabase.openFile(
    File file, {
    String? encryptionKey,
    String appVersion = '1.0.0+1',
    DateTime Function()? nowUtc,
  }) {
    final executor = NativeDatabase(
      file,
      setup: (rawDb) {
        if (encryptionKey != null) {
          final escaped = encryptionKey.replaceAll("'", "''");
          rawDb.execute("PRAGMA key = '$escaped';");
        }
      },
    );
    return AppDatabase(
      executor,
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

  @override
  int get schemaVersion => 1;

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
      if (from > to || from < 1) {
        throw DbFailure(
          code: DbFailureCode.migrationFailed,
          operation: 'on_upgrade',
          detailCode: 'unsupported_migration_${from}_to_$to',
        );
      }
      // Future schema migrations (v2+) will be dispatched here.
    },
    beforeOpen: (details) async {
      await DbPragmas.applyAndVerify(this, isInMemory: isInMemory);
      await DbTriggers.verifyInstalled(this);
    },
  );
}
