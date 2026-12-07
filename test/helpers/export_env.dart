/// Real-IO test setup for the export flow: a file database, the real
/// reader, exporter, file store and backup, in a temp folder.
/// Fictional fixture data only.
library;

import 'dart:io';

import 'package:finsoft_rating/app/export_labels_l10n.dart';
import 'package:finsoft_rating/application/ports/actor.dart';
import 'package:finsoft_rating/application/ports/app_failure.dart';
import 'package:finsoft_rating/application/ports/clock.dart';
import 'package:finsoft_rating/application/ports/file_store.dart';
import 'package:finsoft_rating/application/ports/result_exporter.dart';
import 'package:finsoft_rating/application/ports/run_repository.dart';
import 'package:finsoft_rating/application/use_cases/confirm_and_export.dart';
import 'package:finsoft_rating/application/use_cases/import_day.dart';
import 'package:finsoft_rating/data/audit/audit_log_service.dart';
import 'package:finsoft_rating/data/backup/sqlite_backup_service.dart';
import 'package:finsoft_rating/data/db/app_database.dart';
import 'package:finsoft_rating/data/excel/excel_result_exporter.dart';
import 'package:finsoft_rating/data/excel/excel_sales_source.dart';
import 'package:finsoft_rating/data/files/local_file_store.dart';
import 'package:finsoft_rating/data/repositories/drift_profile_repository.dart';
import 'package:finsoft_rating/data/repositories/drift_roster_repository.dart';
import 'package:finsoft_rating/data/repositories/drift_run_repository.dart';
import 'package:finsoft_rating/data/repositories/drift_settings_repository.dart';
import 'package:finsoft_rating/data/seed/mock_roster_seed.dart';
import 'package:finsoft_rating/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rating_core/rating_core.dart';

final class FixedClock implements Clock {
  @override
  DateTime nowUtc() => DateTime.utc(2026, 12, 2, 18);
}

const exportActor = Actor(id: 'op-1', role: 'manager');
final azL10n = lookupAppLocalizations(const Locale('az'));

/// A real day on disk: file database, real reader, exporter, file store
/// and backup service, in a temp folder. Fictional fixture data only.
final class ExportEnv {
  ExportEnv({
    required this.db,
    required this.root,
    required this.runs,
    required this.files,
    required this.checked,
  });

  final AppDatabase db;
  final Directory root;
  final DriftRunRepository runs;
  final LocalFileStore files;
  final ImportChecked checked;

  String get exportDir => p.join(root.path, 'export');
  String get archiveDir => p.join(root.path, 'archive');
  String get backupDir => p.join(root.path, 'backups');

  ConfirmAndExport flow({
    ResultExporter? exporter,
    FileStore? fileStore,
    RunRepository? runRepository,
    String? backupDir,
  }) => ConfirmAndExport(
    exporter: exporter ?? ExcelResultExporter(),
    fileStore: fileStore ?? files,
    runs: runRepository ?? runs,
    backup: SqliteBackupService(db, AuditLogService(db), FixedClock()),
    labels: exportLabelsFrom(azL10n),
    exportDir: exportDir,
    archiveDir: archiveDir,
    backupDir: backupDir ?? this.backupDir,
    actor: exportActor,
  );

  List<String> exported() =>
      Directory(exportDir).listSync().map((e) => p.basename(e.path)).toList()
        ..sort();

  List<String> archived() => Directory(archiveDir).existsSync()
      ? Directory(archiveDir)
            .listSync(recursive: true)
            .whereType<File>()
            .map((e) => p.basename(e.path))
            .toList()
      : const [];

  Future<StoredRun> run() async =>
      ((await runs.listRuns()) as Ok<List<StoredRun>, AppFailure>).value
          .singleWhere((r) => r.id == checked.draft!.id);

  Future<List<String>> auditCodes() async => [
    for (final e in await db.select(db.auditLog).get()) e.actionCode,
  ];
}

Future<ExportEnv> exportEnv() async {
  final clock = FixedClock();
  final root = Directory.systemTemp.createTempSync('finsoft_export_');
  addTearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });
  for (final dir in ['export', 'archive', 'backups', 'temp']) {
    Directory(p.join(root.path, dir)).createSync();
  }
  final db = AppDatabase.openFile(
    File(p.join(root.path, 'app.db')),
    nowUtc: clock.nowUtc,
  );
  addTearDown(db.close);
  final audit = AuditLogService(db, nowUtc: clock.nowUtc);
  final profiles = DriftProfileRepository(db, audit, clock);
  final roster = DriftRosterRepository(db, audit, clock);
  final runs = DriftRunRepository(db, audit, clock);
  await profiles.ensureDefaultProfileExists(exportActor);
  for (final name in mockRosterNames) {
    await roster.createEmployee(fullName: name, actor: exportActor);
  }
  final files = LocalFileStore(clock);
  final importDay = ImportDay(
    profiles: profiles,
    roster: roster,
    settings: DriftSettingsRepository(db, audit, clock),
    runs: runs,
    salesSource: ExcelSalesSource(files),
    fileStore: files,
    tempRootDir: p.join(root.path, 'temp'),
    actor: exportActor,
  );
  final pending =
      await importDay.read(
            sourcePath: p.join('test', 'fixtures', 'finsoft_mock_basic.xlsx'),
          )
          as ImportNeedsDateSelection;
  final preview =
      await importDay.selectDate(pending, LocalDate(2026, 12, 2))
          as ImportPreview;
  final checked = await importDay.check(preview) as ImportChecked;
  expect(checked.stage, ImportStage.ready);
  return ExportEnv(
    db: db,
    root: root,
    runs: runs,
    files: files,
    checked: checked,
  );
}

Future<DraftFile> writeDefaultDraft(
  ExportEnv env,
  ConfirmAndExport flow,
) async {
  final written = await flow.writeDraft(
    env.checked,
    baseName: flow.defaultBaseName(env.checked),
  );
  return (written as Ok<DraftFile, AppFailure>).value;
}
