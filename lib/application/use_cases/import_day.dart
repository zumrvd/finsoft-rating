import 'dart:convert';

import 'package:rating_core/rating_core.dart';

import '../ports/actor.dart';
import '../ports/app_failure.dart';
import '../ports/file_store.dart';
import '../ports/parser_profile.dart';
import '../ports/profile_repository.dart';
import '../ports/roster_repository.dart';
import '../ports/run_repository.dart';
import '../ports/sales_source.dart';
import '../ports/settings_repository.dart';

/// Why [ImportDay] refused something it was asked to do.
enum ImportFailureCode {
  /// A required column has no header in the mapping.
  mappingRequiredMissing,

  /// One header was chosen for two columns (compared like headers are
  /// matched, with `buildStatusKey` folding).
  mappingDuplicateHeader,

  /// The chosen date is not one of the dates found in the file.
  dateNotInFile,

  /// Settings and the active parser profile do not form valid
  /// `RatingSettings` (for example overlapping status lists).
  invalidRatingSettings,

  /// A decision was given without a reason (AGENTS §2.2).
  reasonRequired,

  /// There is nothing to confirm (the issue is gone or already resolved).
  nothingToConfirm,

  /// The staged copy's bytes differ from the ones shown in the preview;
  /// the copy is deleted and the user picks the file again.
  stagedCopyChanged,
}

/// The real steps of [ImportDay.check], reported before each starts
/// (DESIGN.md loading stage).
enum ImportCheckStep {
  /// "Fayl oxunur": the staged copy is read again and must hash to the
  /// SHA-256 of the previewed bytes.
  readFile,

  /// "Adlar uyğunlaşdırılır": `buildRanking` matches every name to the
  /// roster, validates the rows, ranks and reconciles (one pure call).
  matchNames,

  /// "Cəmlər yoxlanılır": the run's version is looked up and the draft is
  /// saved with the reconciled row counts.
  checkTotals,
}

/// Typed failure of an [ImportDay] step.
final class ImportFailure extends AppFailure {
  /// Creates an [ImportFailure].
  const ImportFailure({required this.code, super.detailCode, super.cause});

  /// Failure category.
  final ImportFailureCode code;

  @override
  String toString() =>
      'ImportFailure(code: ${code.name}, detailCode: $detailCode)';
}

/// Where a checked run stands (blueprint Interface section, Rating states).
enum ImportStage {
  /// At least one blocking issue: export is impossible until it is fixed.
  blocked,

  /// No blocking issue, but an issue still needs the user's confirmation.
  needsConfirmation,

  /// Every check passed and every confirmation is recorded.
  ready,
}

/// Everything read and loaded for one file; reused when the user picks a
/// date or records a decision, so the same bytes (same SHA-256) are checked.
final class ImportContext {
  /// Creates an [ImportContext].
  const ImportContext({
    required this.sourcePath,
    required this.reading,
    required this.profileRecord,
    required this.roster,
    required this.appSettings,
    required this.profile,
  });

  /// The file the user chose (never read again; the staged copy is used).
  final String sourcePath;

  /// The staged, gate-checked and parsed copy.
  final SalesReading reading;

  /// The active parser profile version used for the reading.
  final ParserProfileRecord profileRecord;

  /// Parsed [profileRecord].
  final ParserProfile profile;

  /// Roster at import time.
  final RosterSnapshot roster;

  /// Settings at import time.
  final AppSettings appSettings;

  /// Distinct valid dates of the data rows, ascending.
  List<LocalDate> get distinctDates {
    final dates = <LocalDate>{
      for (final row in reading.day.rows)
        if (row.kind == RowKind.data && row.date != null) row.date!,
    };
    return dates.toList()..sort();
  }
}

/// Result of an [ImportDay] step.
sealed class ImportOutcome {
  const ImportOutcome();
}

/// The file could not be used (gate, read, profile or database failure).
final class ImportFailed extends ImportOutcome {
  /// Creates an [ImportFailed].
  const ImportFailed(this.failure);

  /// Why.
  final AppFailure failure;
}

/// The layout does not match the active profile. Nothing is guessed: the
/// user maps the columns ([ImportDay.saveColumnMapping]) and imports again.
final class ImportUnrecognizedLayout extends ImportOutcome {
  /// Creates an [ImportUnrecognizedLayout].
  const ImportUnrecognizedLayout({
    required this.sourcePath,
    required this.layout,
    required this.profileRecord,
    required this.profile,
  });

  /// The file to import again after mapping.
  final String sourcePath;

  /// Found headers (top rows) versus expected columns.
  final UnrecognizedLayoutFailure layout;

  /// The profile version that did not match.
  final ParserProfileRecord profileRecord;

  /// Parsed [profileRecord].
  final ParserProfile profile;
}

/// The file holds several dates and none was chosen: the user picks one.
final class ImportNeedsDateSelection extends ImportOutcome {
  /// Creates an [ImportNeedsDateSelection].
  const ImportNeedsDateSelection({required this.context, required this.dates});

  /// The reading to continue with.
  final ImportContext context;

  /// Exact dates found, ascending.
  final List<LocalDate> dates;
}

/// The file was read and is shown to the user before anything is checked
/// or saved ("Bu düzgün fayldır?"). [ImportDay.check] continues it;
/// [ImportDay.discard] drops it.
final class ImportPreview extends ImportOutcome {
  /// Creates an [ImportPreview].
  const ImportPreview({required this.context, required this.selectedDate});

  /// The reading to check.
  final ImportContext context;

  /// The date the user chose (`null` when the file had at most one date).
  final LocalDate? selectedDate;

  /// The data rows of the file, in file order (total and blank rows left
  /// out).
  List<RawSaleRow> get dataRows => [
    for (final row in context.reading.day.rows)
      if (row.kind == RowKind.data) row,
  ];

  /// The date the check will use: the chosen one, or the file's only date.
  LocalDate? get fileDate {
    if (selectedDate != null) return selectedDate;
    final dates = context.distinctDates;
    return dates.length == 1 ? dates.single : null;
  }
}

/// The day was checked by `buildRanking`.
final class ImportChecked extends ImportOutcome {
  /// Creates an [ImportChecked].
  const ImportChecked({
    required this.context,
    required this.selectedDate,
    required this.resolutions,
    required this.ranking,
    required this.draft,
    required this.nextVersion,
    required this.latestFinal,
  });

  /// The reading that was checked.
  final ImportContext context;

  /// The date the user chose (`null` when the file had a single date).
  final LocalDate? selectedDate;

  /// Decisions applied to this check.
  final List<IssueResolution> resolutions;

  /// Core result: issues, ranking and reconciliation.
  final RankingResult ranking;

  /// The saved draft run, so progress survives a crash. `null` when no run
  /// date is known, or when the date already has a final run (the corrected
  /// version's draft needs a reason first, S24).
  final StoredRun? draft;

  /// Version the export of this date would get (`null` without a run date).
  final int? nextVersion;

  /// Latest final run of the same date, if any: the UI warns at once.
  final StoredRun? latestFinal;

  /// Blocked, needs confirmation, or ready.
  ImportStage get stage {
    final unresolved = ranking.issues.where((i) => !i.isResolved);
    if (unresolved.any((i) => i.severity == IssueSeverity.blocking) ||
        ranking.reconciliation == null) {
      return ImportStage.blocked;
    }
    if (unresolved.any((i) => i.severity == IssueSeverity.needsConfirmation)) {
      return ImportStage.needsConfirmation;
    }
    return ranking.canExport ? ImportStage.ready : ImportStage.blocked;
  }

  /// The unresolved missing-status-column issue, if any (confirmed with a
  /// reason via [ImportDay.applyResolutions]).
  ValidationIssue? get pendingMissingStatus {
    for (final issue in ranking.issues) {
      if (issue.code == ValidationIssueCode.missingStatusColumn &&
          !issue.isResolved) {
        return issue;
      }
    }
    return null;
  }
}

/// The user's column choice: the exact header text per column, or `null`
/// for an optional column the file does not have.
typedef ColumnMapping = Map<SalesColumn, String?>;

/// Imports one day's sales file (blueprint "Reading the FinSoft export"):
/// loads the active profile, roster and settings, reads the file through
/// [SalesSource] (copy-first, gates, isolate parse), asks for a date when
/// the file has several and shows a preview. Only when the user confirms
/// the preview does [check] run `buildRanking` and save the draft run. It
/// never guesses a layout or a date.
final class ImportDay {
  /// Creates an [ImportDay].
  const ImportDay({
    required this.profiles,
    required this.roster,
    required this.settings,
    required this.runs,
    required this.salesSource,
    required this.fileStore,
    required this.tempRootDir,
    required this.actor,
  });

  /// Parser profile versions.
  final ProfileRepository profiles;

  /// Employees (no aliases, A-018).
  final RosterRepository roster;

  /// Application settings.
  final SettingsRepository settings;

  /// Draft and final runs.
  final RunRepository runs;

  /// Reads the sales file.
  final SalesSource salesSource;

  /// Deletes staged copies of abandoned imports.
  final FileStore fileStore;

  /// Private folder for staged copies.
  final String tempRootDir;

  /// Who imports (recorded on drafts, decisions and profile versions).
  final Actor actor;

  /// Reads [sourcePath]: a refusal, an unrecognized layout, the date
  /// question, or an [ImportPreview]. Nothing is checked or saved yet.
  Future<ImportOutcome> read({required String sourcePath}) async {
    final ParserProfileRecord record;
    switch (await profiles.getActiveProfile()) {
      case Ok(:final value):
        record = value;
      case Err(:final error):
        return ImportFailed(error);
    }
    final ParserProfile profile;
    switch (ParserProfile.fromJsonString(record.configJson)) {
      case Ok(:final value):
        profile = value;
      case Err(:final error):
        return ImportFailed(error);
    }
    final RosterSnapshot rosterSnapshot;
    switch (await roster.loadRosterSnapshot()) {
      case Ok(:final value):
        rosterSnapshot = value;
      case Err(:final error):
        return ImportFailed(error);
    }
    final AppSettings appSettings;
    switch (await settings.load()) {
      case Ok(:final value):
        appSettings = value;
      case Err(:final error):
        return ImportFailed(error);
    }

    final SalesReading reading;
    switch (await salesSource.readDay(
      sourcePath: sourcePath,
      profile: profile,
      tempRootDir: tempRootDir,
    )) {
      case Ok(:final value):
        reading = value;
      case Err(error: final UnrecognizedLayoutFailure layout):
        return ImportUnrecognizedLayout(
          sourcePath: sourcePath,
          layout: layout,
          profileRecord: record,
          profile: profile,
        );
      case Err(:final error):
        return ImportFailed(error);
    }

    final context = ImportContext(
      sourcePath: sourcePath,
      reading: reading,
      profileRecord: record,
      profile: profile,
      roster: rosterSnapshot,
      appSettings: appSettings,
    );
    final dates = context.distinctDates;
    if (dates.length > 1) {
      return ImportNeedsDateSelection(context: context, dates: dates);
    }
    return ImportPreview(context: context, selectedDate: null);
  }

  /// Continues [pending] with the user's [date] (one of `pending.dates`)
  /// and returns the preview for that date.
  Future<ImportOutcome> selectDate(
    ImportNeedsDateSelection pending,
    LocalDate date,
  ) async {
    if (!pending.dates.contains(date)) {
      return ImportFailed(
        ImportFailure(
          code: ImportFailureCode.dateNotInFile,
          detailCode: date.toIsoString(),
        ),
      );
    }
    return ImportPreview(context: pending.context, selectedDate: date);
  }

  /// Checks the confirmed [preview] in three real steps, calling [onStep]
  /// (and awaiting it) before each, and saves the draft run. A staged copy
  /// that changed since the preview fails closed and is deleted; so does
  /// any failure before the draft exists.
  Future<ImportOutcome> check(
    ImportPreview preview, {
    Future<void> Function(ImportCheckStep step)? onStep,
  }) async {
    final context = preview.context;
    await onStep?.call(ImportCheckStep.readFile);
    switch (await fileStore.sha256OfFile(context.reading.stagedPath)) {
      case Err(:final error):
        await discard(context);
        return ImportFailed(error);
      case Ok(:final value) when value != context.reading.sha256:
        await discard(context);
        return const ImportFailed(
          ImportFailure(code: ImportFailureCode.stagedCopyChanged),
        );
      case Ok():
        break;
    }
    final outcome = await _check(
      context,
      preview.selectedDate,
      const [],
      onStep: onStep,
    );
    if (outcome is ImportFailed) await discard(context);
    return outcome;
  }

  /// Checks [checked] again with [resolutions] (each with a reason) and
  /// saves them on the draft. S22 uses it for the missing status column;
  /// S23 for every other decision.
  Future<ImportOutcome> applyResolutions(
    ImportChecked checked,
    List<IssueResolution> resolutions,
  ) => _check(checked.context, checked.selectedDate, resolutions);

  /// Confirms the missing status column of [checked] with the user's
  /// [reason]: every row of the chosen date then counts as approved. A blank
  /// reason is refused.
  Future<ImportOutcome> confirmMissingStatusColumn(
    ImportChecked checked,
    String reason,
  ) async {
    final issue = checked.pendingMissingStatus;
    if (issue == null) {
      return const ImportFailed(
        ImportFailure(code: ImportFailureCode.nothingToConfirm),
      );
    }
    final trimmed = reason.trim();
    if (trimmed.isEmpty) {
      return const ImportFailed(
        ImportFailure(code: ImportFailureCode.reasonRequired),
      );
    }
    return applyResolutions(checked, [
      for (final r in checked.resolutions)
        if (r.issueId != issue.id) r,
      IssueResolution(issueId: issue.id, confirmed: true, reason: trimmed),
    ]);
  }

  /// Validates [mapping] and saves it as a new version of the profile that
  /// did not match. Only the six columns change; everything else is kept.
  /// The caller then imports the file again with [run].
  Future<Result<ParserProfileRecord, AppFailure>> saveColumnMapping(
    ImportUnrecognizedLayout layout,
    ColumnMapping mapping,
  ) async {
    final owner = <String, SalesColumn>{};
    for (final column in SalesColumn.values) {
      final header = mapping[column]?.trim();
      if (header == null || header.isEmpty) {
        if (column.isRequired) {
          return Err(
            ImportFailure(
              code: ImportFailureCode.mappingRequiredMissing,
              detailCode: column.name,
            ),
          );
        }
        continue;
      }
      final key = buildStatusKey(header);
      if (owner.containsKey(key)) {
        return Err(
          ImportFailure(
            code: ImportFailureCode.mappingDuplicateHeader,
            detailCode: column.name,
          ),
        );
      }
      owner[key] = column;
    }

    final json = layout.profile.toJson();
    json['columnAliases'] = <String, Object?>{
      for (final column in SalesColumn.values)
        column.name: [
          if (mapping[column]?.trim() case final h? when h.isNotEmpty) h,
        ],
    };
    final String configJson;
    switch (ParserProfile.fromJson(json)) {
      case Ok(:final value):
        configJson = jsonEncode(value.toJson());
      case Err(:final error):
        return Err(error);
    }
    return profiles.saveNewProfileVersion(
      name: layout.profileRecord.name,
      configJson: configJson,
      actor: actor,
    );
  }

  /// Deletes the staged copy of an abandoned import.
  Future<void> discard(ImportContext context) =>
      fileStore.deleteTempFile(context.reading.stagedPath);

  Future<ImportOutcome> _check(
    ImportContext context,
    LocalDate? selectedDate,
    List<IssueResolution> resolutions, {
    Future<void> Function(ImportCheckStep step)? onStep,
  }) async {
    await onStep?.call(ImportCheckStep.matchNames);

    final RatingSettings ratingSettings;
    try {
      ratingSettings = _ratingSettings(context, resolutions);
    } on ArgumentError catch (e) {
      return ImportFailed(
        ImportFailure(
          code: ImportFailureCode.invalidRatingSettings,
          detailCode: e.name,
          cause: e,
        ),
      );
    }
    final day = context.reading.day;
    final ranking = buildRanking(
      DayInput(
        selectedDate: selectedDate,
        rows: day.rows,
        structuralFlags: day.structuralFlags,
        sourceSha256: day.sourceSha256,
      ),
      context.roster,
      ratingSettings,
    );

    await onStep?.call(ImportCheckStep.checkTotals);
    final runDate = ranking.runDate;
    if (runDate == null) {
      return ImportChecked(
        context: context,
        selectedDate: selectedDate,
        resolutions: resolutions,
        ranking: ranking,
        draft: null,
        nextVersion: null,
        latestFinal: null,
      );
    }

    final int nextVersion;
    switch (await runs.getNextVersionForDate(runDate)) {
      case Ok(:final value):
        nextVersion = value;
      case Err(:final error):
        return ImportFailed(error);
    }
    StoredRun? latestFinal;
    StoredRun? draft;
    if (nextVersion > 1) {
      switch (await runs.listRuns()) {
        case Ok(:final value):
          latestFinal = _latestFinal(value, runDate);
        case Err(:final error):
          return ImportFailed(error);
      }
    } else {
      final accounting = ranking.reconciliation?.rowAccounting;
      switch (await runs.createOrReplaceDraftRun(
        runDate: runDate,
        versionNo: nextVersion,
        sourceSha256: context.reading.sha256,
        parserProfileId: context.profileRecord.id,
        issues: ranking.issues,
        resolutions: resolutions,
        rowsRead: accounting?.rowsRead ?? day.rows.length,
        rowsApproved: accounting?.approvedCount ?? 0,
        actor: actor,
      )) {
        case Ok(:final value):
          draft = value;
        case Err(:final error):
          return ImportFailed(error);
      }
    }
    return ImportChecked(
      context: context,
      selectedDate: selectedDate,
      resolutions: resolutions,
      ranking: ranking,
      draft: draft,
      nextVersion: nextVersion,
      latestFinal: latestFinal,
    );
  }

  static RatingSettings _ratingSettings(
    ImportContext context,
    List<IssueResolution> resolutions,
  ) {
    final s = context.appSettings;
    return RatingSettings(
      // Status words come only from the profile (A-007).
      approvedStatuses: context.profile.approvedStatuses,
      excludedStatuses: context.profile.excludedStatuses,
      perRowCeiling: Money.fromMinorUnits(s.perRowCeilingMinor),
      flagZeroAmounts: s.flagZeroAmounts,
      tieBreakerMode: s.tieBreakerMode,
      fileTotalScope: s.fileTotalScope,
      resolutions: {for (final r in resolutions) r.issueId: r},
    );
  }

  static StoredRun? _latestFinal(List<StoredRun> runs, LocalDate date) {
    StoredRun? best;
    for (final run in runs) {
      if (run.runDate == date &&
          run.status == RunStatus.finalized &&
          (best == null || run.versionNo > best.versionNo)) {
        best = run;
      }
    }
    return best;
  }
}
