import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:rating_core/rating_core.dart';

import '../application/ports/share_actions.dart';
import '../application/ports/actor.dart';
import '../application/ports/app_failure.dart';
import '../application/ports/audit_recorder.dart';
import '../application/ports/backup_service.dart';
import '../application/ports/clock.dart';
import '../application/ports/file_store.dart';
import '../application/history/correction_target.dart';
import '../application/ports/integrity_probe.dart';
import '../application/use_cases/verify_integrity.dart';
import '../data/db/drift_integrity_probe.dart';
import '../application/ports/profile_repository.dart';
import '../application/ports/result_exporter.dart';
import '../application/ports/roster_repository.dart';
import '../application/ports/run_repository.dart';
import '../application/ports/sales_source.dart';
import '../application/ports/settings_repository.dart';
import '../application/use_cases/confirm_and_export.dart';
import '../application/use_cases/import_day.dart';
import '../data/system/windows_share_actions.dart';
import '../data/audit/audit_log_service.dart';
import '../data/audit/drift_audit_recorder.dart';
import '../data/backup/sqlite_backup_service.dart';
import '../data/clock/system_clock.dart';
import '../data/db/app_database.dart';
import '../data/excel/excel_result_exporter.dart';
import '../data/excel/excel_sales_source.dart';
import '../data/files/local_file_store.dart';
import '../data/repositories/drift_profile_repository.dart';
import '../data/repositories/drift_roster_repository.dart';
import '../data/repositories/drift_run_repository.dart';
import '../data/repositories/drift_settings_repository.dart';
import '../l10n/app_localizations.dart';
import 'app_locale.dart';
import 'export_labels_l10n.dart';
import 'money_formatter.dart';
import 'startup.dart';

export 'app_locale.dart';

/// How this build starts: where the data lives and whether to seed mock
/// employees. Overridden in tests.
@immutable
final class AppEnvironment {
  /// Creates an [AppEnvironment].
  const AppEnvironment({
    required this.resolveDataDir,
    required this.seedMockRoster,
  });

  /// Resolves (and creates) the private data folder.
  final Future<Result<String, StartupFailure>> Function() resolveDataDir;

  /// True only in debug builds: release builds start with an empty roster.
  final bool seedMockRoster;
}

/// The real environment: `%LOCALAPPDATA%\FinSoftRating`, and the mock
/// roster only when `kDebugMode`.
final appEnvironmentProvider = Provider<AppEnvironment>(
  (ref) => const AppEnvironment(
    resolveDataDir: resolveDataDir,
    seedMockRoster: kDebugMode,
  ),
);

/// Clock used by every adapter.
final clockProvider = Provider<Clock>((ref) => const SystemClock());

/// Runs [AppStartup] once. The app shows the shell only for `Ok`; an `Err`
/// or a thrown error shows the startup error screen. No automatic retry:
/// startup touches the database file and must not loop.
final startupProvider = FutureProvider<Result<StartedApp, StartupFailure>>((
  ref,
) async {
  final env = ref.watch(appEnvironmentProvider);
  final dir = await env.resolveDataDir();
  final String dataDir;
  switch (dir) {
    case Ok(:final value):
      dataDir = value;
    case Err(:final error):
      return Err(error);
  }
  final result = await AppStartup(
    dataDir: dataDir,
    seedMockRoster: env.seedMockRoster,
    clock: ref.watch(clockProvider),
  ).run();
  if (result case Ok(:final value)) ref.onDispose(value.db.close);
  return result;
}, retry: (_, _) => null);

/// The started app. Read only below the shell, which exists only after a
/// successful start.
final startedAppProvider = Provider<StartedApp>(
  (ref) => switch (ref.watch(startupProvider)) {
    AsyncData(value: Ok(:final value)) => value,
    _ => throw StateError('startup_not_complete'),
  },
);

/// The open, verified database.
final appDatabaseProvider = Provider<AppDatabase>(
  (ref) => ref.watch(startedAppProvider).db,
);

/// Settings as loaded at startup (S31 adds editing).
final appSettingsProvider = Provider<AppSettings>(
  (ref) => ref.watch(startedAppProvider).settings,
);

/// The local manager (A-001: one user, no PIN).
final actorProvider = Provider<Actor>((ref) => AppStartup.managerActor);

/// Hash-chained audit log.
final auditLogServiceProvider = Provider<AuditLogService>(
  (ref) => AuditLogService(
    ref.watch(appDatabaseProvider),
    nowUtc: ref.watch(clockProvider).nowUtc,
  ),
);

/// Audit entries for decisions no repository write records (the review).
final auditRecorderProvider = Provider<AuditRecorder>(
  (ref) => DriftAuditRecorder(ref.watch(auditLogServiceProvider)),
);

/// Employees (read-only roster, no aliases; A-018, A-019).
final rosterRepositoryProvider = Provider<RosterRepository>(
  (ref) => DriftRosterRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(auditLogServiceProvider),
    ref.watch(clockProvider),
  ),
);

/// Runs, rows and issues.
final runRepositoryProvider = Provider<RunRepository>(
  (ref) => DriftRunRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(auditLogServiceProvider),
    ref.watch(clockProvider),
  ),
);

/// Parser profiles.
final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => DriftProfileRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(auditLogServiceProvider),
    ref.watch(clockProvider),
  ),
);

/// Settings.
final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => DriftSettingsRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(auditLogServiceProvider),
    ref.watch(clockProvider),
  ),
);

/// Verified backups and restores.
final backupServiceProvider = Provider<BackupService>(
  (ref) => SqliteBackupService(
    ref.watch(appDatabaseProvider),
    ref.watch(auditLogServiceProvider),
    ref.watch(clockProvider),
  ),
);

/// Copy-first staging of untrusted files.
/// Database-side integrity checks (S30).
final integrityProbeProvider = Provider<IntegrityProbe>(
  (ref) => DriftIntegrityProbe(
    ref.watch(appDatabaseProvider),
    ref.watch(auditLogServiceProvider),
  ),
);

/// "Bütövlüyü yoxla" (S30).
final verifyIntegrityProvider = Provider<VerifyIntegrity>(
  (ref) => VerifyIntegrity(
    probe: ref.watch(integrityProbeProvider),
    runs: ref.watch(runRepositoryProvider),
    fileStore: ref.watch(fileStoreProvider),
    audit: ref.watch(auditRecorderProvider),
    actor: ref.watch(actorProvider),
  ),
);

final fileStoreProvider = Provider<FileStore>(
  (ref) => LocalFileStore(ref.watch(clockProvider)),
);

/// Opens the result file in Excel or Explorer, or puts it on the
/// clipboard (S26). Nothing is sent automatically.
final shareActionsProvider = Provider<ShareActions>(
  (ref) => const WindowsShareActions(),
);

/// Reads a day's sales from a FinSoft `.xlsx` export.
final salesSourceProvider = Provider<SalesSource>(
  (ref) => ExcelSalesSource(ref.watch(fileStoreProvider)),
);

/// Writes and verifies the result `.xlsx`.
final resultExporterProvider = Provider<ResultExporter>(
  (ref) => ExcelResultExporter(),
);

/// Azerbaijani strings outside a widget context (labels, window title).
final appLocalizationsProvider = Provider<AppLocalizations>(
  (ref) => lookupAppLocalizations(appLocale),
);

/// Workbook texts, from `app_az.arb` only.
final exportLabelsProvider = Provider<ExportLabels>(
  (ref) => exportLabelsFrom(ref.watch(appLocalizationsProvider)),
);

/// Screen money formatting with the configured currency symbol (A-008).
final moneyFormatterProvider = Provider<MoneyFormatter>(
  (ref) => MoneyFormatter(
    currencySymbol: ref.watch(appSettingsProvider).currencySymbol,
  ),
);

/// The three main pages.
enum AppPage {
  /// Daily rating.
  rating,

  /// Employee roster.
  employees,

  /// Past runs.
  history,
}

/// The page shown in the shell.
final class SelectedPageNotifier extends Notifier<AppPage> {
  @override
  AppPage build() => AppPage.rating;

  /// Shows [page].
  void select(AppPage page) => state = page;
}

/// Selected main page.
final selectedPageProvider = NotifierProvider<SelectedPageNotifier, AppPage>(
  SelectedPageNotifier.new,
);

/// The final run a corrected version is being made for (S30), or `null`.
/// Set on Tarixçə, read on Bugün; the two pages never import each other.
final class CorrectionTargetNotifier extends Notifier<CorrectionTarget?> {
  @override
  CorrectionTarget? build() => null;

  /// Starts a corrected version of [target].
  void set(CorrectionTarget target) => state = target;

  /// Leaves correction mode.
  void clear() => state = null;
}

/// Current corrected-version target.
final correctionTargetProvider =
    NotifierProvider<CorrectionTargetNotifier, CorrectionTarget?>(
      CorrectionTargetNotifier.new,
    );

/// Number of employees in the roster (active and inactive).
final rosterCountProvider = FutureProvider<Result<int, AppFailure>>((
  ref,
) async {
  final result = await ref.watch(rosterRepositoryProvider).listEmployees();
  return switch (result) {
    Ok(:final value) => Ok(value.length),
    Err(:final error) => Err(error),
  };
});

/// Private folder for staged copies of imported files.
final tempRootDirProvider = Provider<String>(
  (ref) => p.join(ref.watch(startedAppProvider).dataDir, 'temp'),
);

/// The import use case.
final importDayProvider = Provider<ImportDay>(
  (ref) => ImportDay(
    profiles: ref.watch(profileRepositoryProvider),
    roster: ref.watch(rosterRepositoryProvider),
    settings: ref.watch(settingsRepositoryProvider),
    runs: ref.watch(runRepositoryProvider),
    salesSource: ref.watch(salesSourceProvider),
    fileStore: ref.watch(fileStoreProvider),
    tempRootDir: ref.watch(tempRootDirProvider),
    actor: ref.watch(actorProvider),
  ),
);

/// Result, archive and backup folders.
final appFoldersProvider = Provider<AppFolders>(
  (ref) => ref.watch(startedAppProvider).folders,
);

/// Writes, renames and approves the draft output file (S25).
final confirmAndExportProvider = Provider<ConfirmAndExport>((ref) {
  final folders = ref.watch(appFoldersProvider);
  return ConfirmAndExport(
    exporter: ref.watch(resultExporterProvider),
    fileStore: ref.watch(fileStoreProvider),
    runs: ref.watch(runRepositoryProvider),
    backup: ref.watch(backupServiceProvider),
    labels: ref.watch(exportLabelsProvider),
    exportDir: folders.exportDir,
    archiveDir: folders.archiveDir,
    backupDir: folders.backupDir,
    secondaryBackupDir: folders.secondaryBackupDir,
    actor: ref.watch(actorProvider),
  );
});

/// Opens the system file dialog for one `.xlsx` file; returns its path or
/// `null` when cancelled. Overridden in tests.
final pickXlsxFileProvider = Provider<Future<String?> Function()>((ref) {
  final title = ref.watch(appLocalizationsProvider).ratingPickFile;
  return () async {
    final files = await FilePicker.pickFiles(
      dialogTitle: title,
      type: FileType.custom,
      allowedExtensions: const ['xlsx'],
    );
    return files.isEmpty ? null : files.first.path;
  };
});

/// The newest final run of any date, for the idle hint.
final latestFinalRunProvider = FutureProvider<Result<StoredRun?, AppFailure>>((
  ref,
) async {
  final result = await ref.watch(runRepositoryProvider).listRuns();
  return switch (result) {
    // listRuns is newest date first, then highest version first.
    Ok(:final value) => Ok(
      value.where((r) => r.status == RunStatus.finalized).firstOrNull,
    ),
    Err(:final error) => Err(error),
  };
});
