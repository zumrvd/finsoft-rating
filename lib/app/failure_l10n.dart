import '../application/ports/app_failure.dart';
import '../application/ports/backup_service.dart';
import '../application/ports/file_store.dart';
import '../application/ports/result_exporter.dart';
import '../application/ports/sales_source.dart';
import '../application/ports/share_actions.dart';
import '../application/use_cases/confirm_and_export.dart';
import '../application/use_cases/import_day.dart';
import '../data/excel/excel_gate_failure.dart';
import '../l10n/app_localizations.dart';
import 'startup.dart';

/// Maps a typed failure to its Azerbaijani message from `app_az.arb`.
/// Every switch is exhaustive, so a new failure code does not compile until
/// it has a message. Unknown failure types get [AppLocalizations.failureUnknown].
String failureMessage(AppLocalizations l10n, AppFailure failure) =>
    switch (failure) {
      RosterFailure(:final code) => _roster(l10n, code),
      RunFailure(:final code) => _run(l10n, code),
      ProfileFailure(:final code) => _profile(l10n, code),
      SettingsFailure(:final code) => _settings(l10n, code),
      BackupFailure(:final code, :final detailCode) => _backup(
        l10n,
        code,
        detailCode,
      ),
      ExportFailure(:final code) => _export(l10n, code),
      ExportFlowFailure(:final code) => _flow(l10n, code),
      EditedFileFailure(:final problem, :final cell) => _edited(
        l10n,
        problem,
        cell ?? '',
      ),
      ShareFailure(:final code) => switch (code) {
        ShareFailureCode.launchFailed => l10n.failureShareLaunch,
        ShareFailureCode.actionFailed => l10n.failureShareAction,
      },
      ExcelGateFailure(:final code) => _gate(l10n, code),
      FileStoreFailure(:final code) => _fileStore(l10n, code),
      SalesSourceFailure(:final code) => _sales(l10n, code),
      UnrecognizedLayoutFailure(:final problem) => _layout(l10n, problem),
      StartupFailure(:final code) => startupFailureMessage(l10n, code),
      ImportFailure(:final code) => _import(l10n, code),
      AuditFailure(:final code) => switch (code) {
        AuditFailureCode.writeFailed => l10n.failureAuditWrite,
      },
      _ => l10n.failureUnknown,
    };

/// Message for a startup failure [code].
String startupFailureMessage(AppLocalizations l10n, StartupFailureCode code) =>
    switch (code) {
      StartupFailureCode.dataFolderUnavailable => l10n.startupFailureDataFolder,
      StartupFailureCode.databaseOpenFailed => l10n.startupFailureDatabaseOpen,
      StartupFailureCode.databaseCorrupt => l10n.startupFailureDatabaseCorrupt,
      StartupFailureCode.triggersInvalid => l10n.startupFailureTriggers,
      StartupFailureCode.auditChainBroken => l10n.startupFailureAuditChain,
      StartupFailureCode.settingsInvalid => l10n.startupFailureSettings,
      StartupFailureCode.profileSetupFailed => l10n.startupFailureProfile,
      StartupFailureCode.mockSeedFailed => l10n.startupFailureSeed,
    };

String _roster(AppLocalizations l10n, RosterFailureCode code) => switch (code) {
  RosterFailureCode.emptyName => l10n.failureRosterEmptyName,
  RosterFailureCode.nameTooLong => l10n.failureRosterNameTooLong,
  RosterFailureCode.formulaInjectionPrefix => l10n.failureRosterFormulaPrefix,
  RosterFailureCode.duplicateActiveName =>
    l10n.failureRosterDuplicateActiveName,
  RosterFailureCode.invalidNameFormat => l10n.failureRosterInvalidNameFormat,
  RosterFailureCode.duplicateExternalId =>
    l10n.failureRosterDuplicateExternalId,
  RosterFailureCode.employeeNotFound => l10n.failureRosterEmployeeNotFound,
  RosterFailureCode.databaseError => l10n.failureDatabase,
};

String _run(AppLocalizations l10n, RunFailureCode code) => switch (code) {
  RunFailureCode.runNotFound => l10n.failureRunNotFound,
  RunFailureCode.notDraft => l10n.failureRunNotDraft,
  RunFailureCode.versionConflict => l10n.failureRunVersionConflict,
  RunFailureCode.correctionReasonRequired =>
    l10n.failureRunCorrectionReasonRequired,
  RunFailureCode.invalidSupersedesRun => l10n.failureRunInvalidSupersedes,
  RunFailureCode.rankingNotExportable => l10n.failureRunRankingNotExportable,
  RunFailureCode.rankingMismatch => l10n.failureRunRankingMismatch,
  RunFailureCode.invalidInput => l10n.failureInvalidInput,
  RunFailureCode.decisionMissing => l10n.failureRunDecisionMissing,
  RunFailureCode.databaseError => l10n.failureDatabase,
};

String _profile(AppLocalizations l10n, ProfileFailureCode code) =>
    switch (code) {
      ProfileFailureCode.profileNotFound => l10n.failureProfileNotFound,
      ProfileFailureCode.noActiveProfile => l10n.failureProfileNoActive,
      ProfileFailureCode.emptyName => l10n.failureProfileEmptyName,
      ProfileFailureCode.invalidConfigJson => l10n.failureProfileInvalidConfig,
      ProfileFailureCode.databaseError => l10n.failureDatabase,
    };

String _settings(AppLocalizations l10n, SettingsFailureCode code) =>
    switch (code) {
      SettingsFailureCode.unknownKey => l10n.failureSettingsUnknownKey,
      SettingsFailureCode.invalidValue => l10n.failureSettingsInvalidValue,
      SettingsFailureCode.databaseError => l10n.failureDatabase,
    };

String _backup(
  AppLocalizations l10n,
  BackupFailureCode code,
  String? detailCode,
) => switch (code) {
  BackupFailureCode.invalidInput => l10n.failureInvalidInput,
  BackupFailureCode.backupFailed => l10n.failureBackupFailed,
  BackupFailureCode.secondaryCopyFailed => l10n.failureBackupSecondaryCopy,
  BackupFailureCode.backupInvalid => l10n.failureBackupInvalid,
  BackupFailureCode.restoreFailed => l10n.failureBackupRestoreFailed,
  // detailCode is the kept safety copy's file name (BackupFailureCode docs).
  BackupFailureCode.restoreFailedSafetyCopyKept =>
    l10n.failureBackupRestoreSafetyCopyKept(detailCode ?? ''),
};

String _export(AppLocalizations l10n, ExportFailureCode code) => switch (code) {
  ExportFailureCode.notExportable => l10n.failureExportNotExportable,
  ExportFailureCode.invalidInput => l10n.failureExportInvalidInput,
  ExportFailureCode.invalidLabels => l10n.failureExportInvalidLabels,
  ExportFailureCode.outputDirMissing => l10n.failureExportOutputDirMissing,
  ExportFailureCode.writeFailed => l10n.failureExportWriteFailed,
  ExportFailureCode.roundTripMismatch => l10n.failureExportRoundTripMismatch,
  ExportFailureCode.renameFailed => l10n.failureExportRenameFailed,
  ExportFailureCode.fileMismatch => l10n.failureExportFileMismatch,
};

String _edited(
  AppLocalizations l10n,
  EditedFileProblem p,
  String cell,
) => switch (p) {
  EditedFileProblem.unreadable => l10n.failureEditedUnreadable,
  EditedFileProblem.timeout => l10n.failureEditedTimeout,
  EditedFileProblem.sheetMissing => l10n.failureEditedSheetMissing,
  EditedFileProblem.nameChanged => l10n.failureEditedNameChanged(cell),
  EditedFileProblem.nameRepeated => l10n.failureEditedNameRepeated(cell),
  EditedFileProblem.amountNotNumber => l10n.failureEditedAmountNotNumber(cell),
  EditedFileProblem.amountNegative => l10n.failureEditedAmountNegative(cell),
  EditedFileProblem.amountInvalid => l10n.failureEditedAmountInvalid(cell),
};

String _flow(AppLocalizations l10n, ExportFlowFailureCode code) =>
    switch (code) {
      ExportFlowFailureCode.notReady => l10n.failureFlowNotReady,
      ExportFlowFailureCode.correctionPending =>
        l10n.failureFlowCorrectionPending,
      ExportFlowFailureCode.draftMissing => l10n.failureFlowDraftMissing,
      ExportFlowFailureCode.outputChanged => l10n.failureFlowOutputChanged,
      ExportFlowFailureCode.archiveMismatch => l10n.failureFlowArchiveMismatch,
    };

String _gate(AppLocalizations l10n, ExcelGateFailureCode code) =>
    switch (code) {
      ExcelGateFailureCode.extensionNotXlsx => l10n.failureFileNotXlsx,
      ExcelGateFailureCode.fileEmpty => l10n.failureFileEmpty,
      ExcelGateFailureCode.fileTooLarge => l10n.failureFileTooLarge,
      ExcelGateFailureCode.passwordProtectedOrLegacy =>
        l10n.failureFilePasswordOrLegacy,
      ExcelGateFailureCode.corruptOrInvalidXlsx => l10n.failureFileCorrupt,
      ExcelGateFailureCode.zipBombOrOversized => l10n.failureFileOversized,
      ExcelGateFailureCode.macroNotAllowed => l10n.failureFileMacro,
      ExcelGateFailureCode.externalLinksNotAllowed =>
        l10n.failureFileExternalLinks,
      ExcelGateFailureCode.inspectionTimeout => l10n.failureFileTimeout,
      ExcelGateFailureCode.inspectionFailed => l10n.failureFileInspectionFailed,
      ExcelGateFailureCode.stagingFailed => l10n.failureFileStagingFailed,
    };

String _fileStore(AppLocalizations l10n, FileStoreFailureCode code) =>
    switch (code) {
      FileStoreFailureCode.invalidInput => l10n.failureInvalidInput,
      FileStoreFailureCode.sourceMissing => l10n.failureFileMissing,
      FileStoreFailureCode.tooLarge => l10n.failureFileTooLarge,
      FileStoreFailureCode.copyFailed => l10n.failureFileStagingFailed,
      FileStoreFailureCode.hashMismatch => l10n.failureFileHashMismatch,
      FileStoreFailureCode.readFailed => l10n.failureFileReadFailed,
    };

String _sales(AppLocalizations l10n, SalesSourceFailureCode code) =>
    switch (code) {
      SalesSourceFailureCode.corruptWorkbook => l10n.failureFileCorrupt,
      SalesSourceFailureCode.tooManyRows => l10n.failureFileTooManyRows,
      SalesSourceFailureCode.readTimeout => l10n.failureFileTimeout,
      SalesSourceFailureCode.readFailed => l10n.failureFileReadFailed,
    };

String _layout(AppLocalizations l10n, LayoutProblem problem) =>
    switch (problem) {
      LayoutProblem.sheetNotFound => l10n.failureLayoutSheetNotFound,
      LayoutProblem.noVisibleSheet => l10n.failureLayoutNoVisibleSheet,
      LayoutProblem.requiredColumnsNotFound =>
        l10n.failureLayoutRequiredColumns,
      LayoutProblem.ambiguousColumn => l10n.failureLayoutAmbiguousColumn,
    };

String _import(AppLocalizations l10n, ImportFailureCode code) => switch (code) {
  ImportFailureCode.mappingRequiredMissing =>
    l10n.failureMappingRequiredMissing,
  ImportFailureCode.mappingDuplicateHeader =>
    l10n.failureMappingDuplicateHeader,
  ImportFailureCode.dateNotInFile => l10n.failureImportDateNotInFile,
  ImportFailureCode.invalidRatingSettings => l10n.failureImportInvalidSettings,
  ImportFailureCode.nothingToConfirm => l10n.failureImportNothingToConfirm,
  ImportFailureCode.notExcludable => l10n.failureImportNotExcludable,
  ImportFailureCode.statusNotAddable => l10n.failureImportStatusNotAddable,
  ImportFailureCode.stagedCopyChanged => l10n.failureImportStagedCopyChanged,
  ImportFailureCode.noCorrectionNeeded => l10n.failureImportNoCorrectionNeeded,
  ImportFailureCode.correctionTargetMissing =>
    l10n.failureImportCorrectionTargetMissing,
  ImportFailureCode.correctionDateMismatch =>
    l10n.failureImportCorrectionDateMismatch,
  ImportFailureCode.correctionTargetChanged =>
    l10n.failureImportCorrectionTargetChanged,
};
