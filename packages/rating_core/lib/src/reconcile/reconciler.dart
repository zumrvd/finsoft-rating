import '../domain/employee.dart';
import '../domain/ranking_result.dart';
import '../domain/rating_settings.dart';
import '../domain/validation_issue.dart';
import '../money/money.dart';
import '../validation/validated_day.dart';
import 'sort_scan_ranking.dart';

/// Result of running all 5 in-memory reconciliation checks on a validated day
/// and its primary ranking rows.
final class ReconciliationOutcome {
  /// Creates an immutable [ReconciliationOutcome].
  ReconciliationOutcome({
    required this.report,
    List<ValidationIssue> issues = const <ValidationIssue>[],
  }) : issues = List<ValidationIssue>.unmodifiable(issues);

  /// Combined reconciliation verdict across all 5 invariants.
  final ReconciliationReport report;

  /// Unmodifiable list of blocking issues emitted for failed checks.
  final List<ValidationIssue> issues;
}

/// Runs all 5 in-memory reconciliation checks independently and returns a
/// [ReconciliationOutcome] collecting every blocking issue without
/// short-circuiting.
///
/// Checks:
/// 1. Row accounting partition balance.
/// 2. Exact integer money accounting conservation.
/// 3. Source file total row cross-check (when present).
/// 4. Dual computation parity against [computeSortScanRanking] (or
///    [secondaryRowsOverride] in tests).
/// 5. Ranking order, competition rank, uniqueness, and roster completeness
///    invariants.
ReconciliationOutcome reconcileDay({
  required ValidatedDay validated,
  required RosterSnapshot roster,
  required RatingSettings settings,
  required List<RankedEmployeeRow> primaryRows,
  List<RankedEmployeeRow>? secondaryRowsOverride,
}) {
  final issues = <ValidationIssue>[];

  // 1. Row accounting check.
  final rowAccounting = validated.rowAccounting;
  if (!rowAccounting.isBalanced) {
    final accounted =
        rowAccounting.approvedCount +
        rowAccounting.excludedStatusCount +
        rowAccounting.excludedDateCount +
        rowAccounting.blankCount +
        rowAccounting.rejectedCount +
        rowAccounting.userExcludedCount +
        rowAccounting.totalRowCount;
    issues.add(
      ValidationIssue(
        id: 'reconciliationMismatch:rowAccounting',
        code: ValidationIssueCode.reconciliationMismatch,
        severity: IssueSeverity.blocking,
        params: <String, String>{
          'check': 'rowAccounting',
          'rowsRead': '${rowAccounting.rowsRead}',
          'accounted': '$accounted',
        },
      ),
    );
  }

  // 2. Money accounting check.
  final approvedInputSum = validated.approvedInputSum;
  final rankingTotalSum = Money.sum(primaryRows.map((row) => row.total));
  final userExcludedSum = validated.userExcludedAmount;
  final moneyAccounting = MoneyAccounting(
    approvedInputSum: approvedInputSum,
    rankingTotalSum: rankingTotalSum,
    userExcludedSum: userExcludedSum,
    fileReportedTotal: validated.fileReportedTotal,
  );
  if (!moneyAccounting.isBalanced) {
    issues.add(
      ValidationIssue(
        id: 'reconciliationMismatch:moneyAccounting',
        code: ValidationIssueCode.reconciliationMismatch,
        severity: IssueSeverity.blocking,
        params: <String, String>{
          'check': 'moneyAccounting',
          'approvedInputSum': approvedInputSum.toCanonicalString(),
          'rankingTotalSum': rankingTotalSum.toCanonicalString(),
          'userExcludedSum': userExcludedSum.toCanonicalString(),
        },
      ),
    );
  }

  // 3. File's own total cross-check against the configured scope (A-009).
  final bool? fileTotalMatched;
  final fileReportedTotal = validated.fileReportedTotal;
  if (fileReportedTotal == null) {
    fileTotalMatched = null;
  } else {
    final expectedTotal = switch (settings.fileTotalScope) {
      FileTotalScope.approvedPlusUserExcluded => approvedInputSum,
      FileTotalScope.allDetailRows => validated.allDetailRowsSum,
    };
    fileTotalMatched = fileReportedTotal == expectedTotal;
    if (!fileTotalMatched) {
      issues.add(
        ValidationIssue(
          id: 'totalRowMismatch:reconcile',
          code: ValidationIssueCode.totalRowMismatch,
          severity: IssueSeverity.blocking,
          params: <String, String>{
            'check': 'fileTotal',
            'scope': settings.fileTotalScope.name,
            'fileReportedTotal': fileReportedTotal.toCanonicalString(),
            'approvedInputSum': approvedInputSum.toCanonicalString(),
            if (expectedTotal != null)
              'expectedTotal': expectedTotal.toCanonicalString(),
          },
        ),
      );
    }
  }

  // 4. Dual computation parity.
  final secondaryRows =
      secondaryRowsOverride ??
      computeSortScanRanking(validated, roster, settings);
  final dualPathMatched = _rowsMatch(primaryRows, secondaryRows);
  if (!dualPathMatched) {
    issues.add(
      ValidationIssue(
        id: 'reconciliationMismatch:dualPath',
        code: ValidationIssueCode.reconciliationMismatch,
        severity: IssueSeverity.blocking,
        params: <String, String>{
          'check': 'dualPath',
          'primaryCount': '${primaryRows.length}',
          'secondaryCount': '${secondaryRows.length}',
        },
      ),
    );
  }

  // 5. Ranking invariants.
  final invariantsPassed = _checkRankingInvariants(
    validated: validated,
    roster: roster,
    settings: settings,
    primaryRows: primaryRows,
  );
  if (!invariantsPassed) {
    issues.add(
      ValidationIssue(
        id: 'reconciliationMismatch:invariants',
        code: ValidationIssueCode.reconciliationMismatch,
        severity: IssueSeverity.blocking,
        params: <String, String>{'check': 'invariants'},
      ),
    );
  }

  final report = ReconciliationReport(
    rowAccounting: rowAccounting,
    moneyAccounting: moneyAccounting,
    dualPathMatched: dualPathMatched,
    invariantsPassed: invariantsPassed,
    fileTotalMatched: fileTotalMatched,
  );

  return ReconciliationOutcome(report: report, issues: issues);
}

bool _rowsMatch(
  List<RankedEmployeeRow> primaryRows,
  List<RankedEmployeeRow> secondaryRows,
) {
  if (primaryRows.length != secondaryRows.length) {
    return false;
  }
  for (var i = 0; i < primaryRows.length; i++) {
    final a = primaryRows[i];
    final b = secondaryRows[i];
    if (a.rank != b.rank ||
        a.employeeId != b.employeeId ||
        a.displayName != b.displayName ||
        a.total != b.total ||
        a.approvedRowCount != b.approvedRowCount ||
        a.isActive != b.isActive) {
      return false;
    }
  }
  return true;
}

bool _checkRankingInvariants({
  required ValidatedDay validated,
  required RosterSnapshot roster,
  required RatingSettings settings,
  required List<RankedEmployeeRow> primaryRows,
}) {
  if (primaryRows.isNotEmpty) {
    if (primaryRows[0].rank != 1) {
      return false;
    }
    for (var i = 1; i < primaryRows.length; i++) {
      final previous = primaryRows[i - 1];
      final current = primaryRows[i];
      if (current.total > previous.total) {
        return false;
      }
      if (current.total == previous.total) {
        if (current.rank != previous.rank) {
          return false;
        }
      } else {
        if (current.rank != i + 1) {
          return false;
        }
      }
    }
  }

  final seenEmployeeIds = <String>{};
  for (final row in primaryRows) {
    if (!seenEmployeeIds.add(row.employeeId)) {
      return false;
    }
    if (!row.isActive && row.approvedRowCount <= 0) {
      return false;
    }
    if (!settings.allowZeroSaleActiveEmployees &&
        row.isActive &&
        row.approvedRowCount <= 0) {
      return false;
    }
  }

  if (settings.allowZeroSaleActiveEmployees) {
    for (final employee in roster.employees) {
      if (employee.isActive && !seenEmployeeIds.contains(employee.id)) {
        return false;
      }
    }
  } else {
    final activeIds = <String>{
      for (final employee in roster.employees)
        if (employee.isActive) employee.id,
    };
    for (final sale in validated.approvedSales) {
      if (activeIds.contains(sale.employeeId) &&
          !seenEmployeeIds.contains(sale.employeeId)) {
        return false;
      }
    }
  }

  return true;
}
