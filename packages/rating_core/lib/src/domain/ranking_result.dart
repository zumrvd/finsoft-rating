import '../money/money.dart';
import 'local_date.dart';
import 'validation_issue.dart';

/// Single employee entry in the computed daily ranking.
final class RankedEmployeeRow {
  /// Creates a [RankedEmployeeRow].
  ///
  /// Throws [ArgumentError] if [rank] is `< 1`, [employeeId] or [displayName]
  /// is empty/whitespace-only, or [approvedRowCount] is `< 0`.
  RankedEmployeeRow({
    required this.rank,
    required this.employeeId,
    required this.displayName,
    required this.total,
    required this.approvedRowCount,
    required this.isActive,
  }) {
    if (rank < 1) {
      throw ArgumentError.value(rank, 'rank', 'Rank must be >= 1.');
    }
    if (employeeId.trim().isEmpty) {
      throw ArgumentError.value(
        employeeId,
        'employeeId',
        'employeeId must not be empty.',
      );
    }
    if (displayName.trim().isEmpty) {
      throw ArgumentError.value(
        displayName,
        'displayName',
        'displayName must not be empty.',
      );
    }
    if (approvedRowCount < 0) {
      throw ArgumentError.value(
        approvedRowCount,
        'approvedRowCount',
        'approvedRowCount must be >= 0.',
      );
    }
  }

  /// 1-based competition rank (`1, 2, 2, 4`).
  final int rank;

  /// Roster employee identifier.
  final String employeeId;

  /// Roster display spelling exported to the output sheet.
  final String displayName;

  /// Exact summed approved sales amount.
  final Money total;

  /// Number of approved input rows summed for this employee.
  final int approvedRowCount;

  /// Whether the employee is active in the roster.
  final bool isActive;
}

/// Complete row-count partition verifying every read row is accounted for.
final class RowAccounting {
  /// Creates a [RowAccounting] summary.
  const RowAccounting({
    required this.rowsRead,
    required this.approvedCount,
    required this.excludedStatusCount,
    required this.excludedDateCount,
    required this.blankCount,
    required this.rejectedCount,
    required this.userExcludedCount,
    required this.totalRowCount,
  });

  /// Total rows read from the data region.
  final int rowsRead;

  /// Rows included in employee ranking sums.
  final int approvedCount;

  /// Rows excluded due to non-approved status.
  final int excludedStatusCount;

  /// Rows excluded due to a non-selected date.
  final int excludedDateCount;

  /// Blank rows skipped.
  final int blankCount;

  /// Rows rejected because of validation errors.
  final int rejectedCount;

  /// Approved rows explicitly excluded by the operator.
  final int userExcludedCount;

  /// Total/subtotal rows excluded from sales.
  final int totalRowCount;

  /// Whether all counts are non-negative and partition [rowsRead] exactly.
  bool get isBalanced {
    if (rowsRead < 0 ||
        approvedCount < 0 ||
        excludedStatusCount < 0 ||
        excludedDateCount < 0 ||
        blankCount < 0 ||
        rejectedCount < 0 ||
        userExcludedCount < 0 ||
        totalRowCount < 0) {
      return false;
    }
    return rowsRead ==
        approvedCount +
            excludedStatusCount +
            excludedDateCount +
            blankCount +
            rejectedCount +
            userExcludedCount +
            totalRowCount;
  }
}

/// Monetary conservation check across approved inputs, ranked totals, and
/// user-excluded rows.
final class MoneyAccounting {
  /// Creates a [MoneyAccounting] summary.
  const MoneyAccounting({
    required this.approvedInputSum,
    required this.rankingTotalSum,
    required this.userExcludedSum,
    this.fileReportedTotal,
  });

  /// Sum of all approved input row amounts before user exclusions.
  final Money approvedInputSum;

  /// Sum of all ranked employee totals.
  final Money rankingTotalSum;

  /// Sum of approved rows excluded by operator decision.
  final Money userExcludedSum;

  /// Optional total reported by a total/subtotal row inside the source file.
  final Money? fileReportedTotal;

  /// Whether [approvedInputSum] equals `rankingTotalSum + userExcludedSum`.
  bool get isBalanced => approvedInputSum == rankingTotalSum + userExcludedSum;
}

/// Combined reconciliation verdict gating export eligibility.
final class ReconciliationReport {
  /// Creates a [ReconciliationReport].
  const ReconciliationReport({
    required this.rowAccounting,
    required this.moneyAccounting,
    required this.dualPathMatched,
    required this.invariantsPassed,
    this.fileTotalMatched,
  });

  /// Row partition verification.
  final RowAccounting rowAccounting;

  /// Monetary conservation verification.
  final MoneyAccounting moneyAccounting;

  /// Whether the primary grouped-map path matched the secondary sort-then-scan
  /// path for every employee.
  final bool dualPathMatched;

  /// Whether all ranking order and completeness invariants passed.
  final bool invariantsPassed;

  /// Whether the file's total row matched the detail sum, or `null` when no
  /// total row existed in the workbook.
  final bool? fileTotalMatched;

  /// Whether every reconciliation gate passed.
  bool get allPassed =>
      rowAccounting.isBalanced &&
      moneyAccounting.isBalanced &&
      dualPathMatched &&
      invariantsPassed &&
      (fileTotalMatched ?? true);
}

/// Immutable output of evaluating a day's sales input against a roster and
/// settings.
final class RankingResult {
  /// Creates an immutable [RankingResult].
  RankingResult({
    this.runDate,
    List<RankedEmployeeRow> rankedRows = const <RankedEmployeeRow>[],
    List<ValidationIssue> issues = const <ValidationIssue>[],
    Map<String, int> statusExclusionCounts = const <String, int>{},
    this.reconciliation,
  }) : rankedRows = List<RankedEmployeeRow>.unmodifiable(rankedRows),
       issues = List<ValidationIssue>.unmodifiable(issues),
       statusExclusionCounts = Map<String, int>.unmodifiable(
         statusExclusionCounts,
       );

  /// Selected calendar date for the run, if known.
  final LocalDate? runDate;

  /// Unmodifiable list of ranked employee rows.
  final List<RankedEmployeeRow> rankedRows;

  /// Unmodifiable list of validation and reconciliation issues.
  final List<ValidationIssue> issues;

  /// Unmodifiable counts of rows excluded per non-approved status token.
  final Map<String, int> statusExclusionCounts;

  /// Reconciliation report, or `null` when blocked before ranking/reconciliation.
  final ReconciliationReport? reconciliation;

  /// Whether the run is safe to confirm and export.
  bool get canExport =>
      runDate != null &&
      reconciliation != null &&
      reconciliation!.allPassed &&
      !issues.any(
        (issue) =>
            issue.severity == IssueSeverity.blocking ||
            (issue.severity == IssueSeverity.needsConfirmation &&
                !issue.isResolved),
      );
}
