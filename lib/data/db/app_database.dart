import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'db_failure.dart';
import 'db_pragmas.dart';

part 'app_database.g.dart';

/// Single-row metadata table tracking the active database schema version.
@DataClassName('AppMetaRow')
class AppMeta extends Table {
  @override
  String get tableName => 'app_meta';

  @override
  bool get isStrict => true;

  /// Enforced single-row primary key (`id = 1`).
  IntColumn get id => integer().check(const CustomExpression<bool>('id = 1'))();

  /// Active database schema version (`>= 1`).
  IntColumn get schemaVersion => integer()
      .named('schema_version')
      .check(const CustomExpression<bool>('schema_version >= 1'))();

  /// Application version string that created or last migrated the schema.
  TextColumn get appVersion => text().named('app_version')();

  /// UTC ISO-8601 timestamp when metadata was initialized.
  TextColumn get createdAt => text().named('created_at')();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Root Drift SQLite database for FinSoft Rating.
@DriftDatabase(tables: [AppMeta])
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
    },
  );
}
