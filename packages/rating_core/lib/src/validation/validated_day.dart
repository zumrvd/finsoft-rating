import '../domain/local_date.dart';
import '../domain/ranking_result.dart';
import '../domain/rating_settings.dart';
import '../domain/sale_row.dart';
import '../domain/validation_issue.dart';
import '../money/money.dart';

/// A single validated, employee-resolved sale row ready for ranking.
final class ApprovedSale {
  /// Creates a validated [ApprovedSale].
  ///
  /// Throws [ArgumentError] if [rowIndex] is `< 1`, or if [employeeId] or
  /// [status] is empty/whitespace-only.
  ApprovedSale({
    required this.rowIndex,
    required this.location,
    required this.employeeId,
    required this.date,
    this.saleId,
    required this.status,
    required this.amount,
  }) {
    if (rowIndex < 1) {
      throw ArgumentError.value(rowIndex, 'rowIndex', 'rowIndex must be >= 1.');
    }
    if (employeeId.trim().isEmpty) {
      throw ArgumentError.value(
        employeeId,
        'employeeId',
        'employeeId must not be empty.',
      );
    }
    if (status.trim().isEmpty) {
      throw ArgumentError.value(status, 'status', 'status must not be empty.');
    }
  }

  /// 1-based source row index from the imported worksheet.
  final int rowIndex;

  /// Source cell location for auditability.
  final CellLocation location;

  /// Resolved roster [Employee.id].
  final String employeeId;

  /// Effective calendar date of the sale.
  final LocalDate date;

  /// Trimmed non-empty sale identifier from the source row, if present.
  final String? saleId;

  /// Normalized canonical status token (or synthetic missing-status marker).
  final String status;

  /// Exact integer minor-unit sale amount.
  final Money amount;
}

/// Structured output of [validateDay] before ranking and dual-path
/// reconciliation.
final class ValidatedDay {
  /// Creates an immutable [ValidatedDay] with unmodifiable collections.
  ValidatedDay({
    required this.effectiveDate,
    List<ApprovedSale> approvedSales = const <ApprovedSale>[],
    required this.fileReportedTotal,
    List<ValidationIssue> issues = const <ValidationIssue>[],
    Map<String, int> statusExclusionCounts = const <String, int>{},
    required this.rowAccounting,
    required this.userExcludedAmount,
    this.allDetailRowsSum,
  }) : approvedSales = List<ApprovedSale>.unmodifiable(approvedSales),
       issues = List<ValidationIssue>.unmodifiable(issues),
       statusExclusionCounts = Map<String, int>.unmodifiable(
         statusExclusionCounts,
       );

  /// Selected or single discovered calendar date, or `null` when undetermined.
  final LocalDate? effectiveDate;

  /// Unmodifiable list of approved sales eligible for ranking.
  final List<ApprovedSale> approvedSales;

  /// Monetary total reported by a workbook total/subtotal row, if present.
  final Money? fileReportedTotal;

  /// Unmodifiable list of deterministic validation issues emitted for the run.
  final List<ValidationIssue> issues;

  /// Unmodifiable histogram of row counts excluded per non-approved status.
  final Map<String, int> statusExclusionCounts;

  /// Exact partition accounting for every row in `input.rows`.
  final RowAccounting rowAccounting;

  /// Exact sum of amounts for rows explicitly excluded by operator decision.
  final Money userExcludedAmount;

  /// Sum of every `RowKind.data` row amount in the file regardless of status
  /// or date, used when [FileTotalScope.allDetailRows] is configured. `null`
  /// when any data row has no parsed amount, so that scope fails closed.
  final Money? allDetailRowsSum;

  /// Sum of all approved input row amounts before operator row exclusions.
  Money get approvedInputSum =>
      Money.sum(approvedSales.map((sale) => sale.amount)) + userExcludedAmount;

  /// Whether any emitted issue has [IssueSeverity.blocking].
  bool get hasBlockingIssues =>
      issues.any((issue) => issue.severity == IssueSeverity.blocking);

  /// Whether any [IssueSeverity.needsConfirmation] issue remains unconfirmed.
  bool get hasUnconfirmedIssues => issues.any(
    (issue) =>
        issue.severity == IssueSeverity.needsConfirmation && !issue.isResolved,
  );
}
