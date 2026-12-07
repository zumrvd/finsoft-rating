import 'package:rating_core/rating_core.dart';

import '../l10n/app_localizations.dart';
import 'money_formatter.dart';

/// Azerbaijani title of an issue [code]. The switch is exhaustive, so a new
/// core code does not compile until it has a title in `app_az.arb`.
String issueTitle(
  AppLocalizations l10n,
  ValidationIssueCode code,
) => switch (code) {
  ValidationIssueCode.unreadableFile => l10n.issueUnreadableFile,
  ValidationIssueCode.missingRequiredColumn => l10n.issueMissingRequiredColumn,
  ValidationIssueCode.missingDateSelection => l10n.issueMissingDateSelection,
  ValidationIssueCode.multipleDatesPresent => l10n.issueMultipleDatesPresent,
  ValidationIssueCode.unparseableAmount => l10n.issueUnparseableAmount,
  ValidationIssueCode.unparseableDate => l10n.issueUnparseableDate,
  ValidationIssueCode.uncachedFormula => l10n.issueUncachedFormula,
  ValidationIssueCode.invalidRowStructure => l10n.issueInvalidRowStructure,
  ValidationIssueCode.missingEmployeeName => l10n.issueMissingEmployeeName,
  ValidationIssueCode.employeeNameTooLong => l10n.issueEmployeeNameTooLong,
  ValidationIssueCode.unresolvedEmployee => l10n.issueUnresolvedEmployee,
  ValidationIssueCode.ambiguousEmployeeMatch =>
    l10n.issueAmbiguousEmployeeMatch,
  ValidationIssueCode.repeatedSaleId => l10n.issueRepeatedSaleId,
  ValidationIssueCode.reconciliationMismatch =>
    l10n.issueReconciliationMismatch,
  ValidationIssueCode.totalRowMismatch => l10n.issueTotalRowMismatch,
  ValidationIssueCode.unknownStatus => l10n.issueUnknownStatus,
  ValidationIssueCode.noRowsForSelectedDate => l10n.issueNoRowsForSelectedDate,
  ValidationIssueCode.negativeEmployeeTotal => l10n.issueNegativeEmployeeTotal,
  ValidationIssueCode.negativeAmount => l10n.issueNegativeAmount,
  ValidationIssueCode.zeroAmount => l10n.issueZeroAmount,
  ValidationIssueCode.overRowCeiling => l10n.issueOverRowCeiling,
  ValidationIssueCode.possibleDuplicateRow => l10n.issuePossibleDuplicateRow,
  ValidationIssueCode.hiddenStructure => l10n.issueHiddenStructure,
  ValidationIssueCode.activeFilterOrMergedCells =>
    l10n.issueActiveFilterOrMergedCells,
  ValidationIssueCode.emptyDataFile => l10n.issueEmptyDataFile,
  ValidationIssueCode.missingStatusColumn => l10n.issueMissingStatusColumn,
  ValidationIssueCode.noApprovedRows => l10n.issueNoApprovedRows,
  ValidationIssueCode.inactiveEmployeeWithSales =>
    l10n.issueInactiveEmployeeWithSales,
  ValidationIssueCode.userExcludedRow => l10n.issueUserExcludedRow,
  ValidationIssueCode.excludedByStatus => l10n.issueExcludedByStatus,
  ValidationIssueCode.excludedByDate => l10n.issueExcludedByDate,
  ValidationIssueCode.blankRowsIgnored => l10n.issueBlankRowsIgnored,
  ValidationIssueCode.totalRowsExcluded => l10n.issueTotalRowsExcluded,
};

/// Where the issue sits: sheet, row and, when known, column.
String? issueLocation(AppLocalizations l10n, ValidationIssue issue) {
  final location = issue.location;
  if (location == null) return null;
  final column = location.column;
  return column == null
      ? l10n.issueLocation(location.sheet, location.row)
      : l10n.issueLocationColumn(location.sheet, location.row, column);
}

/// What the user needs to decide: the unmatched name, the amount or the
/// status with its row count, from the issue parameters. Empty when the
/// issue has none of them.
List<String> issueDetails(
  AppLocalizations l10n,
  MoneyFormatter money,
  ValidationIssue issue,
) {
  final p = issue.params;
  return [
    if (p['normalizedName'] case final name? when name.isNotEmpty)
      l10n.issueDetailName(name),
    if (issue.code == ValidationIssueCode.unknownStatus)
      (p['status'] ?? '').isEmpty
          ? l10n.issueDetailBlankStatus(int.tryParse(p['count'] ?? '') ?? 0)
          : l10n.issueDetailStatus(
              p['status']!,
              int.tryParse(p['count'] ?? '') ?? 0,
            ),
    if (canonicalMoney(p['amount']) case final amount?)
      l10n.issueDetailAmount(money.format(amount)),
  ];
}

/// Parses the core's canonical amount text (`-1250.50`), or `null`.
Money? canonicalMoney(String? text) {
  final m = RegExp(r'^(-?)(\d+)\.(\d{2})$').firstMatch(text ?? '');
  if (m == null || m.group(2)!.length > 16) return null;
  final minor = int.parse(m.group(2)!) * 100 + int.parse(m.group(3)!);
  return Money.fromMinorUnits(m.group(1)!.isEmpty ? minor : -minor);
}
