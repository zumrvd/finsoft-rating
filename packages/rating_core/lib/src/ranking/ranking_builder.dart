import '../domain/employee.dart';
import '../domain/ranking_result.dart';
import '../domain/rating_settings.dart';
import '../domain/sale_row.dart';
import '../money/money.dart';
import '../names/azerbaijani_collation.dart';
import '../validation/day_validator.dart';
import '../validation/validated_day.dart';

/// Validates [day] against [roster] and [settings], then computes the primary
/// grouped ranking when there are no blocking validation issues.
///
/// If validation emits any blocking issue, returns a fail-closed
/// [RankingResult] with empty `rankedRows` and `reconciliation: null`.
/// Otherwise delegates to [rankValidatedDay], which leaves `reconciliation` as
/// `null` until dual-path reconciliation is attached.
RankingResult buildRanking(
  DayInput day,
  RosterSnapshot roster,
  RatingSettings settings,
) {
  final validated = validateDay(day, roster, settings);
  if (validated.hasBlockingIssues) {
    return RankingResult(
      runDate: validated.effectiveDate,
      rankedRows: const <RankedEmployeeRow>[],
      issues: validated.issues,
      statusExclusionCounts: validated.statusExclusionCounts,
      reconciliation: null,
    );
  }
  return rankValidatedDay(validated, roster, settings);
}

/// Computes a [RankingResult] from an already-validated [validated] day.
///
/// Leaves `reconciliation` as `null` so `canExport` remains fail-closed `false`
/// until reconciliation is run.
RankingResult rankValidatedDay(
  ValidatedDay validated,
  RosterSnapshot roster,
  RatingSettings settings,
) {
  final rankedRows = computeGroupedRanking(validated, roster, settings);
  return RankingResult(
    runDate: validated.effectiveDate,
    rankedRows: rankedRows,
    issues: validated.issues,
    statusExclusionCounts: validated.statusExclusionCounts,
    reconciliation: null,
  );
}

/// Computes sorted, competition-ranked [RankedEmployeeRow] entries using the
/// primary grouped-map aggregation path.
///
/// Aggregates exact minor-unit [Money] totals per employee, optionally appends
/// zero-sale active employees when [RatingSettings.allowZeroSaleActiveEmployees]
/// is `true`, includes inactive employees only when they have approved sales,
/// sorts according to [RatingSettings.tieBreakerMode], and assigns `1, 2, 2, 4`
/// competition ranks.
List<RankedEmployeeRow> computeGroupedRanking(
  ValidatedDay validated,
  RosterSnapshot roster,
  RatingSettings settings,
) {
  final rosterById = <String, Employee>{
    for (final employee in roster.employees) employee.id: employee,
  };

  final aggregates = <String, _EmployeeAggregate>{};
  for (final sale in validated.approvedSales) {
    final employee = rosterById[sale.employeeId];
    if (employee == null) {
      throw ArgumentError.value(
        sale.employeeId,
        'validated.approvedSales',
        'ApprovedSale references unknown employeeId "${sale.employeeId}".',
      );
    }
    final existing = aggregates[employee.id];
    if (existing == null) {
      aggregates[employee.id] = _EmployeeAggregate(
        employee: employee,
        total: sale.amount,
        approvedRowCount: 1,
      );
    } else {
      existing.total = existing.total + sale.amount;
      existing.approvedRowCount += 1;
    }
  }

  if (settings.allowZeroSaleActiveEmployees) {
    for (final employee in roster.employees) {
      if (employee.isActive && !aggregates.containsKey(employee.id)) {
        aggregates[employee.id] = _EmployeeAggregate(
          employee: employee,
          total: Money.zero,
          approvedRowCount: 0,
        );
      }
    }
  }

  if (aggregates.isEmpty) {
    return const <RankedEmployeeRow>[];
  }

  final entries = aggregates.values.toList(growable: false);
  switch (settings.tieBreakerMode) {
    case TieBreakerMode.azerbaijaniAlphabetThenId:
      entries.sort((a, b) {
        final totalCmp = b.total.compareTo(a.total);
        if (totalCmp != 0) {
          return totalCmp;
        }
        final nameCmp = AzerbaijaniCollation.compare(
          a.employee.fullName,
          b.employee.fullName,
        );
        if (nameCmp != 0) {
          return nameCmp;
        }
        return a.employee.id.compareTo(b.employee.id);
      });
  }

  final ranked = <RankedEmployeeRow>[];
  var currentRank = 1;
  for (var i = 0; i < entries.length; i++) {
    final entry = entries[i];
    if (i > 0 && entry.total != entries[i - 1].total) {
      currentRank = i + 1;
    }
    ranked.add(
      RankedEmployeeRow(
        rank: currentRank,
        employeeId: entry.employee.id,
        displayName: entry.employee.fullName,
        total: entry.total,
        approvedRowCount: entry.approvedRowCount,
        isActive: entry.employee.isActive,
      ),
    );
  }

  return List<RankedEmployeeRow>.unmodifiable(ranked);
}

final class _EmployeeAggregate {
  _EmployeeAggregate({
    required this.employee,
    required this.total,
    required this.approvedRowCount,
  });

  final Employee employee;
  Money total;
  int approvedRowCount;
}
