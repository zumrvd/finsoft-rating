import 'sale_row.dart';

/// Severity classification controlling whether an issue blocks export,
/// requires explicit human confirmation, or is purely informational.
enum IssueSeverity {
  /// Hard stop: export is disabled with no override.
  blocking,

  /// Requires explicit user confirmation and recorded reason before export.
  needsConfirmation,

  /// Informational summary count that does not block export.
  info,
}

/// Machine-readable issue codes emitted by core validation and reconciliation.
///
/// User-facing Azerbaijani messages are mapped exclusively in the UI ARB layer.
enum ValidationIssueCode {
  // Blocking
  /// Source file could not be read or failed intake gates.
  unreadableFile,

  /// Required column was missing from the detected header.
  missingRequiredColumn,

  /// Run has no selected calendar date.
  missingDateSelection,

  /// Multiple distinct dates appeared in the data without single-date selection.
  multipleDatesPresent,

  /// Monetary cell failed strict parsing.
  unparseableAmount,

  /// Date cell failed strict calendar parsing.
  unparseableDate,

  /// Formula cell lacked a cached value.
  uncachedFormula,

  /// Row structure could not be interpreted safely.
  invalidRowStructure,

  /// Data row had an empty employee name.
  missingEmployeeName,

  /// Normalized employee name exceeded [maxEmployeeNameLength].
  employeeNameTooLong,

  /// Employee name or external ID could not be matched to an active employee.
  unresolvedEmployee,

  /// Employee name matched more than one roster entry or alias.
  ambiguousEmployeeMatch,

  /// Duplicate sale ID appeared in the imported rows.
  repeatedSaleId,

  /// One or more reconciliation invariants failed.
  reconciliationMismatch,

  /// Workbook total row disagreed with summed detail rows.
  totalRowMismatch,

  /// Row status (including blank) is in neither `approvedStatuses` nor
  /// `excludedStatuses`. Cleared only by changing settings (A-007).
  unknownStatus,

  /// Data rows exist but none matches the selected date.
  noRowsForSelectedDate,

  /// An employee's final total after all confirmations is below zero (A-010).
  negativeEmployeeTotal,

  // Needs confirmation
  /// Approved row had a strictly negative monetary amount.
  negativeAmount,

  /// Approved row had a zero monetary amount.
  zeroAmount,

  /// Approved row exceeded the configured per-row ceiling.
  overRowCeiling,

  /// Two or more rows share employee, date, status, and amount.
  possibleDuplicateRow,

  /// Workbook contains hidden sheets, rows, or columns.
  hiddenStructure,

  /// Workbook contains active filters or merged cells in data rows.
  activeFilterOrMergedCells,

  /// File contained zero data rows.
  emptyDataFile,

  /// Status column was missing from the workbook header.
  missingStatusColumn,

  /// Rows exist for the selected date but none is approved after status
  /// filtering.
  noApprovedRows,

  /// An inactive roster employee had approved sales in the run.
  inactiveEmployeeWithSales,

  /// Row was explicitly excluded by the operator.
  userExcludedRow,

  // Info
  /// Rows excluded because their status is not in `approvedStatuses`.
  excludedByStatus,

  /// Rows excluded because their date did not match `selectedDate`.
  excludedByDate,

  /// Blank rows skipped during import.
  blankRowsIgnored,

  /// Total/subtotal rows excluded from sales sums.
  totalRowsExcluded,
}

/// Operator decision recorded for a specific [ValidationIssue].
final class IssueResolution {
  /// Creates an [IssueResolution] for non-empty [issueId].
  ///
  /// Throws [ArgumentError] if [issueId] is empty or whitespace-only.
  IssueResolution({
    required this.issueId,
    required this.confirmed,
    this.reason = '',
    this.mappedEmployeeId,
    this.saveAlias = false,
    this.excludeRow = false,
  }) {
    if (issueId.trim().isEmpty) {
      throw ArgumentError.value(
        issueId,
        'issueId',
        'IssueResolution issueId must not be empty.',
      );
    }
  }

  /// Identifier of the [ValidationIssue] this decision resolves.
  final String issueId;

  /// Whether the operator confirmed proceeding with this issue.
  final bool confirmed;

  /// Operator-recorded justification text.
  final String reason;

  /// Employee ID manually chosen to resolve an unresolved/ambiguous name.
  final String? mappedEmployeeId;

  /// Whether the chosen mapping should be persisted as an [EmployeeAlias].
  final bool saveAlias;

  /// Whether the operator chose to exclude the offending row from ranking.
  final bool excludeRow;
}

/// Structured validation or reconciliation finding with typed parameters only.
final class ValidationIssue {
  /// Creates a [ValidationIssue] with non-empty [id] and unmodifiable [params].
  ///
  /// Throws [ArgumentError] if [id] is empty/whitespace-only or [rowIndex] is
  /// provided and less than `1`.
  ValidationIssue({
    required this.id,
    required this.code,
    required this.severity,
    this.location,
    Map<String, String> params = const <String, String>{},
    this.rowIndex,
    this.isResolved = false,
  }) : params = Map<String, String>.unmodifiable(params) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(
        id,
        'id',
        'ValidationIssue id must not be empty.',
      );
    }
    if (rowIndex != null && rowIndex! < 1) {
      throw ArgumentError.value(rowIndex, 'rowIndex', 'rowIndex must be >= 1.');
    }
  }

  /// Stable identifier for linking with [IssueResolution] records.
  final String id;

  /// Machine-readable issue code.
  final ValidationIssueCode code;

  /// Issue severity level.
  final IssueSeverity severity;

  /// Optional source cell location where the issue occurred.
  final CellLocation? location;

  /// Unmodifiable machine parameters (codes, IDs, counts, canonical amounts).
  /// Never contains formatted user-facing prose.
  final Map<String, String> params;

  /// Optional 1-based source row index.
  final int? rowIndex;

  /// Whether a confirmation or mapping resolution has satisfied this issue.
  final bool isResolved;
}
