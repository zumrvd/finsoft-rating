import 'package:rating_core/rating_core.dart';

import '../ports/actor.dart';
import '../ports/app_failure.dart';
import '../ports/backup_service.dart';
import '../ports/file_store.dart';
import '../ports/result_exporter.dart';
import '../ports/run_repository.dart';
import 'import_day.dart';

/// The draft output file of a checked day (A-024): written, read back and
/// hashed as soon as the result shows, recorded on the draft run, and
/// approved only through [ConfirmAndExport.approve].
final class DraftFile {
  /// Creates a [DraftFile].
  const DraftFile({
    required this.path,
    required this.sha256,
    this.amountOverrides = const <String, Money>{},
    this.edited = false,
  });

  /// Where the file is.
  final String path;

  /// Lowercase hex SHA-256 of the file as written.
  final String sha256;

  /// Edited amounts the file holds (allowed red rows, A-023, or amounts
  /// changed in Excel).
  final Map<String, Money> amountOverrides;

  /// Whether the user changed the file in Excel (A-024). An edited file is
  /// always written again by the app before approval: only its amounts are
  /// carried over, so the approved file is one the app wrote and verified.
  final bool edited;

  /// File name with `.xlsx`.
  String get fileName => path.split(RegExp(r'[\\/]')).last;

  /// File name without `.xlsx`.
  String get baseName => fileName.endsWith('.xlsx')
      ? fileName.substring(0, fileName.length - '.xlsx'.length)
      : fileName;
}

/// A draft file the user changed in Excel, read back (A-024).
final class DraftReread {
  /// Creates a [DraftReread].
  const DraftReread({required this.file, required this.shown});

  /// The file with its new hash, recorded on the draft run.
  final DraftFile file;

  /// The amount the file now shows for every ranked employee (by ID).
  final Map<String, Money> shown;
}

/// Archive copies made by an approval that failed later, so a retry does
/// not copy them again.
final class ArchivedFiles {
  /// Creates [ArchivedFiles].
  const ArchivedFiles({required this.sourcePath, required this.outputPath});

  /// Archive copy of the source file.
  final String sourcePath;

  /// Archive copy of the result file.
  final String outputPath;
}

/// Why an approval or a draft write was refused before any file work.
enum ExportFlowFailureCode {
  /// The day is not ready (open issues or no exportable ranking).
  notReady,

  /// A corrected version (v2) waits for the user's confirmation.
  correctionPending,

  /// No draft run is saved for the day.
  draftMissing,

  /// The draft file changed or vanished since it was written.
  outputChanged,

  /// The archive copy's hash differs from the file it copies.
  archiveMismatch,
}

/// Typed refusal of [ConfirmAndExport].
final class ExportFlowFailure extends AppFailure {
  /// Creates an [ExportFlowFailure].
  const ExportFlowFailure({required this.code, super.detailCode});

  /// Why.
  final ExportFlowFailureCode code;

  @override
  String toString() => 'ExportFlowFailure(code: ${code.name})';
}

/// Result of [ConfirmAndExport.approve].
sealed class ApprovalOutcome {
  const ApprovalOutcome();
}

/// The run is final. [backupFailure] is set when the post-run backup
/// failed: the run stays final and the backup is retried at next startup.
final class ApprovalDone extends ApprovalOutcome {
  /// Creates an [ApprovalDone].
  const ApprovalDone({
    required this.run,
    required this.file,
    this.backupFailure,
  });

  /// The final run.
  final StoredRun run;

  /// The approved file.
  final DraftFile file;

  /// The backup failure, if any.
  final AppFailure? backupFailure;
}

/// The approval stopped; the run is still a draft. [file] is the current
/// draft file (rewritten when edits had to be written first) and
/// [archived] the archive copies already made, both for the retry.
final class ApprovalFailed extends ApprovalOutcome {
  /// Creates an [ApprovalFailed].
  const ApprovalFailed({
    required this.failure,
    required this.file,
    this.archived,
  });

  /// Why.
  final AppFailure failure;

  /// The draft file to retry with.
  final DraftFile file;

  /// Archive copies already made.
  final ArchivedFiles? archived;
}

/// Writes the draft output file and approves it (blueprint safe export,
/// re-scoped by A-024): steps 2–5 (temp write, read-back, hash,
/// non-overwriting rename) run when the result shows; approval re-checks
/// the day and the file, archives the source and the result (step 6),
/// finalizes the run in one transaction (step 7), then backs up.
final class ConfirmAndExport {
  /// Creates a [ConfirmAndExport].
  const ConfirmAndExport({
    required this.exporter,
    required this.fileStore,
    required this.runs,
    required this.backup,
    required this.labels,
    required this.exportDir,
    required this.archiveDir,
    required this.backupDir,
    required this.actor,
    this.secondaryBackupDir,
  });

  /// Writes and verifies result files.
  final ResultExporter exporter;

  /// Hashes, renames, archives and deletes files.
  final FileStore fileStore;

  /// Draft and final runs.
  final RunRepository runs;

  /// Post-run database backup.
  final BackupService backup;

  /// Workbook texts from `app_az.arb`.
  final ExportLabels labels;

  /// Folder for result files.
  final String exportDir;

  /// Read-only archive folder (never auto-deleted, A-006).
  final String archiveDir;

  /// Backup folder.
  final String backupDir;

  /// Optional second backup folder.
  final String? secondaryBackupDir;

  /// Who acts.
  final Actor actor;

  /// The file name the export of [checked] gets by default (A-004).
  String defaultBaseName(ImportChecked checked) {
    final date = checked.ranking.runDate;
    final version = checked.nextVersion ?? 1;
    if (date == null) return labels.fileNamePrefix;
    return '${labels.fileNamePrefix}_${date.toIsoString()}'
        '${version > 1 ? '_v$version' : ''}';
  }

  /// Writes the draft file of [checked] (steps 2–5) under [baseName] and
  /// records it on the draft run. [replacing], an older draft file of the
  /// same import, is deleted first, but only while it is exactly as the
  /// app wrote it (an edited file is never deleted). A file that cannot be
  /// recorded is deleted again (fail closed).
  Future<Result<DraftFile, AppFailure>> writeDraft(
    ImportChecked checked, {
    required String baseName,
    Map<String, Money> amountOverrides = const <String, Money>{},
    List<ExportNote> notes = const <ExportNote>[],
    DraftFile? replacing,
  }) async {
    final refusal = _refusal(checked);
    if (refusal != null) return Err(refusal);
    if (replacing != null) await _deleteIfUntouched(replacing);
    final ExportResult written;
    switch (await exporter.export(
      _request(checked, amountOverrides, notes, baseName: baseName),
    )) {
      case Ok(:final value):
        written = value;
      case Err(:final error):
        return Err(error);
    }
    switch (await runs.recordDraftOutput(
      draftRunId: checked.draft!.id,
      outputPath: written.path,
      outputSha256: written.sha256,
      actor: actor,
    )) {
      case Ok():
        return Ok(
          DraftFile(
            path: written.path,
            sha256: written.sha256,
            amountOverrides: Map.unmodifiable(amountOverrides),
          ),
        );
      case Err(:final error):
        await fileStore.deleteTempFile(written.path);
        return Err(error);
    }
  }

  /// Renames the draft [file] of [checked] to [newBaseName] (A-025),
  /// never over another file, and records the new path.
  Future<Result<DraftFile, AppFailure>> renameDraft(
    ImportChecked checked,
    DraftFile file,
    String newBaseName,
  ) async {
    final draft = checked.draft;
    if (draft == null) {
      return const Err(
        ExportFlowFailure(code: ExportFlowFailureCode.draftMissing),
      );
    }
    final String path;
    switch (await fileStore.renameNoOverwrite(file.path, newBaseName)) {
      case Ok(:final value):
        path = value;
      case Err(:final error):
        return Err(error);
    }
    final renamed = DraftFile(
      path: path,
      sha256: file.sha256,
      amountOverrides: file.amountOverrides,
      edited: file.edited,
    );
    switch (await runs.recordDraftOutput(
      draftRunId: draft.id,
      outputPath: path,
      outputSha256: file.sha256,
      actor: actor,
    )) {
      case Ok():
        return Ok(renamed);
      case Err(:final error):
        // Put the old name back so the record still points at the file.
        await fileStore.renameNoOverwrite(path, file.baseName);
        return Err(error);
    }
  }

  /// Checks whether the user changed the draft [file] of [checked] in
  /// Excel (A-024). An unchanged file gives `null`. A changed one is read
  /// back through the safe reader: every ranked employee's amount, nothing
  /// else. Its new hash is recorded on the draft run (audit-logged) and the
  /// returned file is marked [DraftFile.edited]. A file that cannot be
  /// read back is refused (fail closed) and nothing is recorded.
  Future<Result<DraftReread?, AppFailure>> rereadDraft(
    ImportChecked checked,
    DraftFile file, {
    List<ExportNote> notes = const <ExportNote>[],
  }) async {
    final draft = checked.draft;
    if (draft == null) {
      return const Err(
        ExportFlowFailure(code: ExportFlowFailureCode.draftMissing),
      );
    }
    final String sha;
    switch (await fileStore.sha256OfFile(file.path)) {
      case Ok(:final value):
        sha = value;
      case Err():
        return const Err(
          ExportFlowFailure(
            code: ExportFlowFailureCode.outputChanged,
            detailCode: 'missing',
          ),
        );
    }
    if (sha == file.sha256) return const Ok(null);
    final Map<String, Money> shown;
    switch (await exporter.readShownTotals(
      _request(checked, file.amountOverrides, notes, baseName: file.baseName),
      file.path,
    )) {
      case Ok(:final value):
        shown = value;
      case Err(:final error):
        return Err(error);
    }
    final computed = {
      for (final r in checked.ranking.rankedRows) r.employeeId: r.total,
    };
    final overrides = {
      for (final MapEntry(:key, :value) in shown.entries)
        if (computed[key] != value) key: value,
    };
    switch (await runs.recordDraftOutput(
      draftRunId: draft.id,
      outputPath: file.path,
      outputSha256: sha,
      actor: actor,
    )) {
      case Ok():
        return Ok(
          DraftReread(
            file: DraftFile(
              path: file.path,
              sha256: sha,
              amountOverrides: Map.unmodifiable(overrides),
              edited: true,
            ),
            shown: Map.unmodifiable(shown),
          ),
        );
      case Err(:final error):
        return Err(error);
    }
  }

  /// Approves [file] for [checked]: re-checks the day (step 1), rewrites
  /// the file first when [amountOverrides] differ from what it holds or
  /// the user edited it in Excel,
  /// checks the file is untouched and reads it back again, archives the
  /// source and the result (step 6, skipped for copies in [archived]),
  /// finalizes the run (step 7) with the [review] summary for Tarixçə,
  /// then makes the post-run backup.
  Future<ApprovalOutcome> approve(
    ImportChecked checked,
    DraftFile file, {
    Map<String, Money> amountOverrides = const <String, Money>{},
    List<ExportNote> notes = const <ExportNote>[],
    ArchivedFiles? archived,
    RunReviewSummary? review,
  }) async {
    ApprovalFailed failed(AppFailure f, DraftFile at, [ArchivedFiles? a]) =>
        ApprovalFailed(failure: f, file: at, archived: a);

    final refusal = _refusal(checked);
    if (refusal != null) return failed(refusal, file, archived);

    var current = file;
    if (current.edited ||
        !_sameAmounts(current.amountOverrides, amountOverrides)) {
      switch (await writeDraft(
        checked,
        baseName: current.baseName,
        amountOverrides: amountOverrides,
        notes: notes,
        replacing: current,
      )) {
        case Ok(:final value):
          current = value;
          archived = null; // The old result copy no longer matches.
        case Err(:final error):
          return failed(error, current, archived);
      }
    }

    switch (await fileStore.sha256OfFile(current.path)) {
      case Ok(:final value) when value == current.sha256:
        break;
      case Ok():
        return failed(
          const ExportFlowFailure(code: ExportFlowFailureCode.outputChanged),
          current,
          archived,
        );
      case Err():
        return failed(
          const ExportFlowFailure(
            code: ExportFlowFailureCode.outputChanged,
            detailCode: 'missing',
          ),
          current,
          archived,
        );
    }
    final request = _request(checked, amountOverrides, notes);
    if (await exporter.verifyFile(request, current.path) case Err(
      :final error,
    )) {
      return failed(error, current, archived);
    }

    var copies = archived;
    if (copies == null) {
      final date = checked.ranking.runDate!.toIsoString();
      final version = checked.nextVersion ?? 1;
      final dir = '$archiveDir/$date';
      final String sourceCopy;
      switch (await fileStore.archiveFileImmutable(
        checked.context.reading.stagedPath,
        dir,
        'source_${date}_v$version.xlsx',
      )) {
        case Ok(:final value)
            when value.sha256 == checked.context.reading.sha256:
          sourceCopy = value.tempPath;
        case Ok():
          return failed(
            const ExportFlowFailure(
              code: ExportFlowFailureCode.archiveMismatch,
              detailCode: 'source',
            ),
            current,
          );
        case Err(:final error):
          return failed(error, current);
      }
      switch (await fileStore.archiveFileImmutable(
        current.path,
        dir,
        current.fileName,
      )) {
        case Ok(:final value) when value.sha256 == current.sha256:
          copies = ArchivedFiles(
            sourcePath: sourceCopy,
            outputPath: value.tempPath,
          );
        case Ok():
          return failed(
            const ExportFlowFailure(
              code: ExportFlowFailureCode.archiveMismatch,
              detailCode: 'output',
            ),
            current,
          );
        case Err(:final error):
          return failed(error, current);
      }
    }

    final StoredRun run;
    switch (await runs.finalizeRun(
      draftRunId: checked.draft!.id,
      ranking: checked.ranking,
      sourceSha256: checked.context.reading.sha256,
      versionNo: checked.draft!.versionNo,
      resolutions: checked.resolutions,
      outputSha256: current.sha256,
      outputPath: current.path,
      archiveSourcePath: copies.sourcePath,
      archiveOutputPath: copies.outputPath,
      actor: actor,
      review: review,
    )) {
      case Ok(:final value):
        run = value;
      case Err(:final error):
        return failed(error, current, copies);
    }

    // After the commit: a failed backup never un-finalizes the run (the
    // backup service audit-logs `backup_failed`).
    final AppFailure? backupFailure = switch (await backup.createBackup(
      backupDir: backupDir,
      secondaryBackupDir: secondaryBackupDir,
      reasonCode: 'post_run',
      actor: actor,
    )) {
      Ok() => null,
      Err(:final error) => error,
    };
    return ApprovalDone(run: run, file: current, backupFailure: backupFailure);
  }

  ExportFlowFailure? _refusal(ImportChecked checked) {
    if (checked.stage != ImportStage.ready ||
        !checked.ranking.canExport ||
        checked.ranking.runDate == null) {
      return const ExportFlowFailure(code: ExportFlowFailureCode.notReady);
    }
    if (checked.needsCorrection) {
      return const ExportFlowFailure(
        code: ExportFlowFailureCode.correctionPending,
      );
    }
    if (checked.draft == null) {
      return const ExportFlowFailure(code: ExportFlowFailureCode.draftMissing);
    }
    return null;
  }

  ExportRequest _request(
    ImportChecked checked,
    Map<String, Money> amountOverrides,
    List<ExportNote> notes, {
    String? baseName,
  }) => ExportRequest(
    ranking: checked.ranking,
    versionNo: checked.nextVersion ?? 1,
    sourceSha256: checked.context.reading.sha256,
    outputDir: exportDir,
    labels: labels,
    notes: notes,
    baseName: baseName,
    amountOverrides: amountOverrides,
  );

  /// Deletes an unapproved draft [file] the user leaves, but only while it
  /// is exactly as the app wrote it.
  Future<void> discardDraft(DraftFile file) => _deleteIfUntouched(file);

  Future<void> _deleteIfUntouched(DraftFile file) async {
    if (await fileStore.sha256OfFile(file.path) case Ok(
      :final value,
    ) when value == file.sha256) {
      await fileStore.deleteTempFile(file.path);
    }
  }

  static bool _sameAmounts(Map<String, Money> a, Map<String, Money> b) =>
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);
}
