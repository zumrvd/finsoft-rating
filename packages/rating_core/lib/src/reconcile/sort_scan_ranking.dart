import '../domain/employee.dart';
import '../domain/ranking_result.dart';
import '../domain/rating_settings.dart';
import '../money/money.dart';
import '../names/azerbaijani_collation.dart';
import '../validation/validated_day.dart';

/// Computes sorted, competition-ranked [RankedEmployeeRow] entries using an
/// independent sort-then-scan path.
///
/// Copies and sorts `validated.approvedSales` by `employeeId` (then
/// `rowIndex`), accumulates exact integer [Money] totals sequentially over
/// contiguous `employeeId` runs without using a sales-summing map, optionally
/// appends zero-sale active employees, sorts according to
/// [RatingSettings.tieBreakerMode], and assigns `1, 2, 2, 4` competition ranks.
List<RankedEmployeeRow> computeSortScanRanking(
  ValidatedDay validated,
  RosterSnapshot roster,
  RatingSettings settings,
) {
  final rosterById = <String, Employee>{
    for (final employee in roster.employees) employee.id: employee,
  };

  final sortedSales = validated.approvedSales.toList(growable: false)
    ..sort((a, b) {
      final idCmp = a.employeeId.compareTo(b.employeeId);
      if (idCmp != 0) {
        return idCmp;
      }
      return a.rowIndex.compareTo(b.rowIndex);
    });

  final entries = <_SortScanEntry>[];
  final seenEmployeeIds = <String>{};
  Employee? currentEmployee;
  var currentTotal = Money.zero;
  var currentCount = 0;

  for (final sale in sortedSales) {
    final employee = rosterById[sale.employeeId];
    if (employee == null) {
      throw ArgumentError.value(
        sale.employeeId,
        'validated.approvedSales',
        'ApprovedSale references unknown employeeId "${sale.employeeId}".',
      );
    }
    if (currentEmployee == null) {
      currentEmployee = employee;
      currentTotal = sale.amount;
      currentCount = 1;
      seenEmployeeIds.add(employee.id);
    } else if (currentEmployee.id == employee.id) {
      currentTotal = currentTotal + sale.amount;
      currentCount += 1;
    } else {
      entries.add(
        _SortScanEntry(
          employee: currentEmployee,
          total: currentTotal,
          approvedRowCount: currentCount,
        ),
      );
      currentEmployee = employee;
      currentTotal = sale.amount;
      currentCount = 1;
      seenEmployeeIds.add(employee.id);
    }
  }

  if (currentEmployee != null) {
    entries.add(
      _SortScanEntry(
        employee: currentEmployee,
        total: currentTotal,
        approvedRowCount: currentCount,
      ),
    );
  }

  if (settings.allowZeroSaleActiveEmployees) {
    for (final employee in roster.employees) {
      if (employee.isActive && seenEmployeeIds.add(employee.id)) {
        entries.add(
          _SortScanEntry(
            employee: employee,
            total: Money.zero,
            approvedRowCount: 0,
          ),
        );
      }
    }
  }

  if (entries.isEmpty) {
    return const <RankedEmployeeRow>[];
  }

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

final class _SortScanEntry {
  const _SortScanEntry({
    required this.employee,
    required this.total,
    required this.approvedRowCount,
  });

  final Employee employee;
  final Money total;
  final int approvedRowCount;
}
