import 'package:rating_core/rating_core.dart';

import 'actor.dart';
import 'app_failure.dart';

/// Lifecycle status of a stored run.
enum RunStatus {
  /// Work in progress; may be replaced.
  draft,

  /// Exported and verified; immutable forever.
  finalized,

  /// Left behind by a crash; immutable, kept as evidence.
  quarantined,
}

/// What the review of a run found, stored with the final run for Tarixçə
/// (DESIGN §11): the orange rows, the red rows corrected and allowed, the
/// issue decisions, and the total the final file shows.
final class RunReviewSummary {
  /// Creates a [RunReviewSummary].
  const RunReviewSummary({
    required this.warnCount,
    required this.fixedRedCount,
    required this.allowedRedCount,
    required this.decisionCount,
    required this.shownTotalMinor,
  });

  /// Orange rows ("⚠ Fərq").
  final int warnCount;

  /// Red rows corrected back to the computed total ("✕ Düzəldilib").
  final int fixedRedCount;

  /// Red rows approved through dialog A ("✕ İcazəli", A-023).
  final int allowedRedCount;

  /// Issue decisions taken (confirmed warnings, excluded rows).
  final int decisionCount;

  /// Total the final file shows, in minor units.
  final int shownTotalMinor;
}

/// Stored run header (money as exact integer minor units).
final class StoredRun {
  /// Creates a [StoredRun].
  const StoredRun({
    required this.id,
    required this.runDate,
    required this.versionNo,
    required this.status,
    required this.sourceSha256,
    required this.parserProfileId,
    required this.grandTotalMinor,
    required this.rowsRead,
    required this.rowsApproved,
    required this.createdAt,
    this.outputSha256,
    this.outputPath,
    this.archiveSourcePath,
    this.archiveOutputPath,
    this.correctionReason,
    this.supersedesRunId,
    this.finalizedAt,
    this.review,
  });

  /// UUID.
  final String id;

  /// Run date.
  final LocalDate runDate;

  /// Daily version (`1` original, `2+` corrections).
  final int versionNo;

  /// Lifecycle status.
  final RunStatus status;

  /// SHA-256 of the copied source file.
  final String sourceSha256;

  /// Exact parser profile version used.
  final String parserProfileId;

  /// Grand total in minor units.
  final int grandTotalMinor;

  /// Data rows read.
  final int rowsRead;

  /// Approved rows.
  final int rowsApproved;

  /// UTC creation time.
  final DateTime createdAt;

  /// SHA-256 of the exported file (final runs).
  final String? outputSha256;

  /// Exported file path (final runs).
  final String? outputPath;

  /// Archived source path (final runs).
  final String? archiveSourcePath;

  /// Archived output path (final runs).
  final String? archiveOutputPath;

  /// Reason for a corrected version.
  final String? correctionReason;

  /// Final run this version corrects.
  final String? supersedesRunId;

  /// UTC finalization time.
  final DateTime? finalizedAt;

  /// The review summary, stored at finalization (`null` before).
  final RunReviewSummary? review;
}

/// Stored ranked row of a run.
final class StoredRunRow {
  /// Creates a [StoredRunRow].
  const StoredRunRow({
    required this.employeeId,
    required this.employeeNameSnapshot,
    required this.rank,
    required this.totalMinor,
    required this.approvedRowCount,
    required this.isActiveSnapshot,
  });

  /// Employee ID.
  final String employeeId;

  /// Roster spelling at run time.
  final String employeeNameSnapshot;

  /// Competition rank.
  final int rank;

  /// Total in minor units.
  final int totalMinor;

  /// Approved rows aggregated.
  final int approvedRowCount;

  /// Active flag at run time.
  final bool isActiveSnapshot;
}

/// Stored issue of a run, with the operator decision when there was one.
final class StoredRunIssue {
  /// Creates a [StoredRunIssue].
  const StoredRunIssue({
    required this.issueId,
    required this.code,
    required this.severity,
    required this.params,
    required this.isResolved,
    this.rowIndex,
    this.location,
    this.confirmed = false,
    this.resolutionReason,
    this.resolvedBy,
    this.resolvedAt,
  });

  /// Core issue ID (links to resolutions).
  final String issueId;

  /// Issue code name (`ValidationIssueCode.name`).
  final String code;

  /// Severity.
  final IssueSeverity severity;

  /// Machine parameters.
  final Map<String, String> params;

  /// Whether the core marked the issue resolved.
  final bool isResolved;

  /// 1-based source row index.
  final int? rowIndex;

  /// Source cell location.
  final CellLocation? location;

  /// Whether the operator confirmed it.
  final bool confirmed;

  /// Operator reason.
  final String? resolutionReason;

  /// Actor ID that resolved it.
  final String? resolvedBy;

  /// UTC resolution time.
  final DateTime? resolvedAt;
}

/// A run with its rows and issues.
final class RunDetail {
  /// Creates a [RunDetail].
  const RunDetail({
    required this.run,
    required this.rows,
    required this.issues,
  });

  /// Run header.
  final StoredRun run;

  /// Ranked rows ordered by rank, then employee ID.
  final List<StoredRunRow> rows;

  /// Issues in stored order.
  final List<StoredRunIssue> issues;
}

/// Persistence port for draft, final, quarantined, and corrected runs.
abstract interface class RunRepository {
  /// Saves the single draft for [runDate] (replacing any existing draft of
  /// that date) with its draft [issues]. [versionNo] must equal
  /// [getNextVersionForDate]; a version above 1 needs a non-empty
  /// [correctionReason] and [supersedesRunId] naming the latest final run of
  /// the date.
  Future<Result<StoredRun, AppFailure>> createOrReplaceDraftRun({
    required LocalDate runDate,
    required int versionNo,
    required String sourceSha256,
    required String parserProfileId,
    required List<ValidationIssue> issues,
    List<IssueResolution> resolutions = const <IssueResolution>[],
    int rowsRead = 0,
    int rowsApproved = 0,
    String? correctionReason,
    String? supersedesRunId,
    required Actor actor,
  });

  /// `1` when [date] has no final run, else the highest final version + 1.
  Future<Result<int, AppFailure>> getNextVersionForDate(LocalDate date);

  /// All `draft` runs (startup recovery, S25).
  Future<Result<List<StoredRun>, AppFailure>> findDraftRuns();

  /// Atomically stores [ranking] as the final snapshot of the draft
  /// [draftRunId]: rows and issues first, then the status flip, then the
  /// `run_finalized` audit entry. [sourceSha256] and [versionNo] must match
  /// the draft (the core ranking carries only the date). [review], when
  /// given, is stored with the run; with no allowed red rows its shown
  /// total must equal the grand total.
  Future<Result<StoredRun, AppFailure>> finalizeRun({
    required String draftRunId,
    required RankingResult ranking,
    required String sourceSha256,
    required int versionNo,
    List<IssueResolution> resolutions = const <IssueResolution>[],
    required String outputSha256,
    required String outputPath,
    required String archiveSourcePath,
    required String archiveOutputPath,
    required Actor actor,
    RunReviewSummary? review,
  });

  /// Records on the draft [draftRunId] the draft output file written for
  /// it (A-024: written as soon as the result shows), so startup recovery
  /// can tell an untouched draft file from any other file. Audit-logged as
  /// `draft_output_recorded` (hash only, never the path).
  Future<Result<StoredRun, AppFailure>> recordDraftOutput({
    required String draftRunId,
    required String outputPath,
    required String outputSha256,
    required Actor actor,
  });

  /// Marks a draft `quarantined` (crash recovery). [reasonCode] is a
  /// lowercase snake_case code, stored in the audit entry only.
  Future<Result<StoredRun, AppFailure>> markRunQuarantined(
    String draftRunId,
    String reasonCode,
    Actor actor,
  );

  /// All runs, newest date first, then highest version first.
  Future<Result<List<StoredRun>, AppFailure>> listRuns();

  /// A run with its rows and issues.
  Future<Result<RunDetail, AppFailure>> getRunDetail(String runId);
}
