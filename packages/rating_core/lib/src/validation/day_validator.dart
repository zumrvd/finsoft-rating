import '../domain/employee.dart';
import '../domain/local_date.dart';
import '../domain/ranking_result.dart';
import '../domain/rating_settings.dart';
import '../domain/sale_row.dart';
import '../domain/validation_issue.dart';
import '../money/money.dart';
import '../names/name_normalizer.dart';
import '../names/status_key.dart';
import 'validated_day.dart';

/// Synthetic status assigned to date-matched rows when the workbook lacks a
/// status column and requires operator confirmation.
const String missingStatusColumnToken = '__missing_status__';

/// Validates [input] deterministically against [roster] and [settings] without
/// performing ranking or sorting.
///
/// Every row in `input.rows` is assigned to exactly one [RowAccounting] bucket
/// so `rowAccounting.isBalanced` is always `true`.
ValidatedDay validateDay(
  DayInput input,
  RosterSnapshot roster,
  RatingSettings settings,
) {
  final issues = <ValidationIssue>[];

  // a. Roster sanity checks and lookup indices.
  final rosterIndex = _buildRosterIndex(roster, issues);

  // b. Structural workbook flags.
  _collectStructuralIssues(input.structuralFlags, settings, issues);

  // Row-scoped issue IDs (`code:row:<rowIndex>`) are only unique when row
  // indices are, so a repeated index stops validation before any row is used.
  if (_addDuplicateRowIndexIssues(input.rows, issues)) {
    return ValidatedDay(
      effectiveDate: input.selectedDate,
      fileReportedTotal: null,
      issues: issues,
      rowAccounting: RowAccounting(
        rowsRead: input.rows.length,
        approvedCount: 0,
        excludedStatusCount: 0,
        excludedDateCount: 0,
        blankCount: 0,
        rejectedCount: input.rows.length,
        userExcludedCount: 0,
        totalRowCount: 0,
      ),
      userExcludedAmount: Money.zero,
    );
  }

  // c. Classify non-data rows and partition data rows.
  var blankCount = 0;
  var totalRowCount = 0;
  var rejectedCount = 0;
  Money? fileReportedTotal;
  final dataRows = <RawSaleRow>[];

  for (final row in input.rows) {
    switch (row.kind) {
      case RowKind.blank:
        blankCount++;
      case RowKind.totalOrSubtotal:
        totalRowCount++;
        fileReportedTotal = _validateTotalRow(row, fileReportedTotal, issues);
      case RowKind.invalidStructure:
        rejectedCount++;
        _emitInvalidStructureIssue(row, issues);
      case RowKind.data:
        dataRows.add(row);
    }
  }

  if (blankCount > 0) {
    issues.add(
      ValidationIssue(
        id: 'blankRowsIgnored:global',
        code: ValidationIssueCode.blankRowsIgnored,
        severity: IssueSeverity.info,
        params: <String, String>{'count': '$blankCount'},
      ),
    );
  }

  if (totalRowCount > 0) {
    issues.add(
      ValidationIssue(
        id: 'totalRowsExcluded:global',
        code: ValidationIssueCode.totalRowsExcluded,
        severity: IssueSeverity.info,
        params: <String, String>{
          'count': '$totalRowCount',
          if (fileReportedTotal != null)
            'fileReportedTotal': fileReportedTotal.toCanonicalString(),
        },
      ),
    );
  }

  if (dataRows.isEmpty) {
    issues.add(
      _makeConfirmableIssue(
        id: 'emptyDataFile:global',
        code: ValidationIssueCode.emptyDataFile,
        settings: settings,
      ),
    );
  }

  // d. Date discovery & filtering on RowKind.data rows.
  final validDateRows = <RawSaleRow>[];
  final distinctDates = <LocalDate>{};

  for (final row in dataRows) {
    if (row.date == null) {
      rejectedCount++;
      if (row.hasUncachedFormula && row.rawDateText == null) {
        issues.add(
          ValidationIssue(
            id: 'uncachedFormula:row:${row.rowIndex}',
            code: ValidationIssueCode.uncachedFormula,
            severity: IssueSeverity.blocking,
            location: row.location,
            rowIndex: row.rowIndex,
          ),
        );
      } else {
        issues.add(
          ValidationIssue(
            id: 'unparseableDate:row:${row.rowIndex}',
            code: ValidationIssueCode.unparseableDate,
            severity: IssueSeverity.blocking,
            location: row.location,
            rowIndex: row.rowIndex,
          ),
        );
      }
      continue;
    }
    distinctDates.add(row.date!);
    validDateRows.add(row);
  }

  final LocalDate? effectiveDate;
  if (input.selectedDate != null) {
    effectiveDate = input.selectedDate;
  } else if (distinctDates.length == 1) {
    effectiveDate = distinctDates.single;
  } else if (distinctDates.length > 1) {
    effectiveDate = null;
    final sortedDates = distinctDates.toList()..sort();
    issues.add(
      ValidationIssue(
        id: 'multipleDatesPresent:global',
        code: ValidationIssueCode.multipleDatesPresent,
        severity: IssueSeverity.blocking,
        params: <String, String>{
          'count': '${sortedDates.length}',
          'dates': sortedDates.map((d) => d.toIsoString()).join(', '),
        },
      ),
    );
    rejectedCount += validDateRows.length;
  } else {
    effectiveDate = null;
    if (dataRows.isEmpty) {
      issues.add(
        ValidationIssue(
          id: 'missingDateSelection:global',
          code: ValidationIssueCode.missingDateSelection,
          severity: IssueSeverity.blocking,
        ),
      );
    }
  }

  var excludedDateCount = 0;
  final dateMatchedRows = <RawSaleRow>[];
  if (effectiveDate != null) {
    for (final row in validDateRows) {
      if (row.date != effectiveDate) {
        excludedDateCount++;
      } else {
        dateMatchedRows.add(row);
      }
    }
    if (excludedDateCount > 0) {
      issues.add(
        ValidationIssue(
          id: 'excludedByDate:global',
          code: ValidationIssueCode.excludedByDate,
          severity: IssueSeverity.info,
          params: <String, String>{
            'count': '$excludedDateCount',
            'effectiveDate': effectiveDate.toIsoString(),
          },
        ),
      );
    }
  }

  // Other-date rows are never dropped silently: a date with zero rows blocks.
  if (effectiveDate != null && dataRows.isNotEmpty && dateMatchedRows.isEmpty) {
    issues.add(
      ValidationIssue(
        id: 'noRowsForSelectedDate:global',
        code: ValidationIssueCode.noRowsForSelectedDate,
        severity: IssueSeverity.blocking,
        params: <String, String>{
          'selectedDate': effectiveDate.toIsoString(),
          'otherDateCount': '$excludedDateCount',
        },
      ),
    );
  }

  // e. Status filtering on date-matched rows (A-007): approved, explicitly
  // excluded, or unknown. Unknown (including blank) blocks; it is cleared only
  // by adding the status to one of the lists, never by a resolution.
  var excludedStatusCount = 0;
  final statusExclusionCounts = <String, int>{};
  final statusApprovedRows = <_StatusApprovedRow>[];
  final unknownStatusRows = <String, List<RawSaleRow>>{};

  for (final row in dateMatchedRows) {
    if (input.structuralFlags.missingStatusColumn) {
      statusApprovedRows.add(
        _StatusApprovedRow(
          row: row,
          normalizedStatus: missingStatusColumnToken,
        ),
      );
      continue;
    }
    final statusLabel = buildStatusKey(row.status ?? '');
    if (settings.approvedStatuses.contains(statusLabel)) {
      statusApprovedRows.add(
        _StatusApprovedRow(row: row, normalizedStatus: statusLabel),
      );
    } else if (settings.excludedStatuses.contains(statusLabel)) {
      excludedStatusCount++;
      statusExclusionCounts[statusLabel] =
          (statusExclusionCounts[statusLabel] ?? 0) + 1;
    } else {
      rejectedCount++;
      unknownStatusRows.putIfAbsent(statusLabel, () => <RawSaleRow>[]).add(row);
    }
  }

  if (dateMatchedRows.isNotEmpty && statusApprovedRows.isEmpty) {
    issues.add(
      _makeConfirmableIssue(
        id: 'noApprovedRows:global',
        code: ValidationIssueCode.noApprovedRows,
        settings: settings,
        params: <String, String>{
          'selectedDate': effectiveDate!.toIsoString(),
          'dateRowCount': '${dateMatchedRows.length}',
        },
      ),
    );
  }

  final sortedExcludedStatuses = statusExclusionCounts.keys.toList()..sort();
  for (final statusToken in sortedExcludedStatuses) {
    issues.add(
      ValidationIssue(
        id: 'excludedByStatus:$statusToken',
        code: ValidationIssueCode.excludedByStatus,
        severity: IssueSeverity.info,
        params: <String, String>{
          'status': statusToken,
          'count': '${statusExclusionCounts[statusToken]}',
        },
      ),
    );
  }

  final sortedUnknownStatuses = unknownStatusRows.keys.toList()..sort();
  for (final statusToken in sortedUnknownStatuses) {
    final rowsForStatus = unknownStatusRows[statusToken]!;
    final first = rowsForStatus.first;
    issues.add(
      ValidationIssue(
        id: 'unknownStatus:$statusToken',
        code: ValidationIssueCode.unknownStatus,
        severity: IssueSeverity.blocking,
        location: first.location,
        rowIndex: first.rowIndex,
        params: <String, String>{
          'status': statusToken,
          'count': '${rowsForStatus.length}',
          'sheet': first.location.sheet,
          'row': '${first.rowIndex}',
        },
      ),
    );
  }

  // f. Row-level formula, amount, employee resolution, and duplicate checks.
  var approvedCount = 0;
  var userExcludedCount = 0;
  var userExcludedAmount = Money.zero;
  final approvedSales = <ApprovedSale>[];
  final seenSaleIds = <String, int>{};
  final seenDuplicateKeys = <_DuplicateKey, int>{};

  for (final entry in statusApprovedRows) {
    final row = entry.row;
    final normalizedStatus = entry.normalizedStatus;

    if (row.hasUncachedFormula) {
      rejectedCount++;
      issues.add(
        ValidationIssue(
          id: 'uncachedFormula:row:${row.rowIndex}',
          code: ValidationIssueCode.uncachedFormula,
          severity: IssueSeverity.blocking,
          location: row.location,
          rowIndex: row.rowIndex,
        ),
      );
      continue;
    }

    final amount = row.amount;
    if (amount == null) {
      rejectedCount++;
      issues.add(
        ValidationIssue(
          id: 'unparseableAmount:row:${row.rowIndex}',
          code: ValidationIssueCode.unparseableAmount,
          severity: IssueSeverity.blocking,
          location: row.location,
          rowIndex: row.rowIndex,
          params: <String, String>{
            if (row.parseFailureCode != null)
              'parseFailureCode': row.parseFailureCode!.name,
          },
        ),
      );
      continue;
    }

    // f.3 Employee resolution.
    final resolutionOutcome = _resolveEmployee(
      row: row,
      amount: amount,
      rosterIndex: rosterIndex,
      settings: settings,
      issues: issues,
    );

    if (resolutionOutcome.rejected) {
      rejectedCount++;
      continue;
    }
    if (resolutionOutcome.userExcluded) {
      userExcludedCount++;
      userExcludedAmount = userExcludedAmount + amount;
      continue;
    }

    final employee = resolutionOutcome.employee!;
    var excludedByConfirmationFlag = false;
    String? exclusionSourceIssueId;

    if (!employee.isActive) {
      final issueId = 'inactiveEmployeeWithSales:row:${row.rowIndex}';
      issues.add(
        _makeConfirmableIssue(
          id: issueId,
          code: ValidationIssueCode.inactiveEmployeeWithSales,
          location: row.location,
          rowIndex: row.rowIndex,
          settings: settings,
          params: <String, String>{'employeeId': employee.id},
        ),
      );
      if (_isExclusionResolution(settings.resolutions[issueId])) {
        excludedByConfirmationFlag = true;
        exclusionSourceIssueId = issueId;
      }
    }

    // f.4 Amount confirmation flags.
    if (amount.isNegative) {
      final issueId = 'negativeAmount:row:${row.rowIndex}';
      issues.add(
        _makeConfirmableIssue(
          id: issueId,
          code: ValidationIssueCode.negativeAmount,
          location: row.location,
          rowIndex: row.rowIndex,
          settings: settings,
          params: <String, String>{'amount': amount.toCanonicalString()},
        ),
      );
      if (!excludedByConfirmationFlag &&
          _isExclusionResolution(settings.resolutions[issueId])) {
        excludedByConfirmationFlag = true;
        exclusionSourceIssueId = issueId;
      }
    } else if (amount.isZero && settings.flagZeroAmounts) {
      final issueId = 'zeroAmount:row:${row.rowIndex}';
      issues.add(
        _makeConfirmableIssue(
          id: issueId,
          code: ValidationIssueCode.zeroAmount,
          location: row.location,
          rowIndex: row.rowIndex,
          settings: settings,
          params: <String, String>{'amount': amount.toCanonicalString()},
        ),
      );
      if (!excludedByConfirmationFlag &&
          _isExclusionResolution(settings.resolutions[issueId])) {
        excludedByConfirmationFlag = true;
        exclusionSourceIssueId = issueId;
      }
    }

    if (amount > settings.perRowCeiling) {
      final issueId = 'overRowCeiling:row:${row.rowIndex}';
      issues.add(
        _makeConfirmableIssue(
          id: issueId,
          code: ValidationIssueCode.overRowCeiling,
          location: row.location,
          rowIndex: row.rowIndex,
          settings: settings,
          params: <String, String>{
            'amount': amount.toCanonicalString(),
            'ceiling': settings.perRowCeiling.toCanonicalString(),
          },
        ),
      );
      if (!excludedByConfirmationFlag &&
          _isExclusionResolution(settings.resolutions[issueId])) {
        excludedByConfirmationFlag = true;
        exclusionSourceIssueId = issueId;
      }
    }

    // f.5 Duplicate checks.
    final trimmedSaleId = row.saleId?.trim();
    final canonicalSaleId = (trimmedSaleId != null && trimmedSaleId.isNotEmpty)
        ? trimmedSaleId
        : null;
    if (canonicalSaleId != null) {
      final firstSaleRow = seenSaleIds[canonicalSaleId];
      if (firstSaleRow != null) {
        rejectedCount++;
        issues.add(
          ValidationIssue(
            id: 'repeatedSaleId:row:${row.rowIndex}',
            code: ValidationIssueCode.repeatedSaleId,
            severity: IssueSeverity.blocking,
            location: row.location,
            rowIndex: row.rowIndex,
            params: <String, String>{
              'saleId': canonicalSaleId,
              'firstRow': '$firstSaleRow',
            },
          ),
        );
        continue;
      }
      seenSaleIds[canonicalSaleId] = row.rowIndex;
    }

    if (excludedByConfirmationFlag) {
      userExcludedCount++;
      userExcludedAmount = userExcludedAmount + amount;
      issues.add(
        ValidationIssue(
          id: 'userExcludedRow:row:${row.rowIndex}',
          code: ValidationIssueCode.userExcludedRow,
          severity: IssueSeverity.needsConfirmation,
          location: row.location,
          rowIndex: row.rowIndex,
          isResolved: true,
          params: <String, String>{
            'sourceIssueId': exclusionSourceIssueId!,
            'amount': amount.toCanonicalString(),
          },
        ),
      );
      continue;
    }

    final duplicateKey = (
      employeeId: employee.id,
      date: effectiveDate!,
      status: normalizedStatus,
      amount: amount,
    );
    final firstDuplicateRow = seenDuplicateKeys[duplicateKey];
    if (firstDuplicateRow != null) {
      final issueId = 'possibleDuplicateRow:row:${row.rowIndex}';
      issues.add(
        _makeConfirmableIssue(
          id: issueId,
          code: ValidationIssueCode.possibleDuplicateRow,
          location: row.location,
          rowIndex: row.rowIndex,
          settings: settings,
          params: <String, String>{
            'firstRow': '$firstDuplicateRow',
            'amount': amount.toCanonicalString(),
          },
        ),
      );
      if (_isExclusionResolution(settings.resolutions[issueId])) {
        userExcludedCount++;
        userExcludedAmount = userExcludedAmount + amount;
        issues.add(
          ValidationIssue(
            id: 'userExcludedRow:row:${row.rowIndex}',
            code: ValidationIssueCode.userExcludedRow,
            severity: IssueSeverity.needsConfirmation,
            location: row.location,
            rowIndex: row.rowIndex,
            isResolved: true,
            params: <String, String>{
              'sourceIssueId': issueId,
              'amount': amount.toCanonicalString(),
            },
          ),
        );
        continue;
      }
    } else {
      seenDuplicateKeys[duplicateKey] = row.rowIndex;
    }

    // f.6 Approved sale.
    approvedCount++;
    approvedSales.add(
      ApprovedSale(
        rowIndex: row.rowIndex,
        location: row.location,
        employeeId: employee.id,
        date: effectiveDate,
        saleId: canonicalSaleId,
        status: normalizedStatus,
        amount: amount,
      ),
    );
  }

  _addNegativeEmployeeTotalIssues(approvedSales, issues);

  return ValidatedDay(
    effectiveDate: effectiveDate,
    approvedSales: approvedSales,
    fileReportedTotal: fileReportedTotal,
    issues: issues,
    statusExclusionCounts: statusExclusionCounts,
    rowAccounting: RowAccounting(
      rowsRead: input.rows.length,
      approvedCount: approvedCount,
      excludedStatusCount: excludedStatusCount,
      excludedDateCount: excludedDateCount,
      blankCount: blankCount,
      rejectedCount: rejectedCount,
      userExcludedCount: userExcludedCount,
      totalRowCount: totalRowCount,
    ),
    userExcludedAmount: userExcludedAmount,
    allDetailRowsSum: _sumAllDetailRows(dataRows),
  );
}

/// Sums every data row amount (any status, any date), or returns `null` when
/// a data row has no parsed amount so the `allDetailRows` total scope cannot
/// match by accident.
Money? _sumAllDetailRows(List<RawSaleRow> dataRows) {
  var sum = Money.zero;
  for (final row in dataRows) {
    final amount = row.amount;
    if (amount == null) {
      return null;
    }
    sum = sum + amount;
  }
  return sum;
}

typedef _DuplicateKey = ({
  String employeeId,
  LocalDate date,
  String status,
  Money amount,
});

final class _StatusApprovedRow {
  const _StatusApprovedRow({required this.row, required this.normalizedStatus});

  final RawSaleRow row;
  final String normalizedStatus;
}

final class _RosterIndex {
  const _RosterIndex({
    required this.employeesById,
    required this.employeesByExternalId,
    required this.activeByNameKey,
    required this.inactiveByNameKey,
  });

  final Map<String, Employee> employeesById;
  final Map<String, List<Employee>> employeesByExternalId;
  final Map<String, Map<String, Employee>> activeByNameKey;
  final Map<String, Map<String, Employee>> inactiveByNameKey;
}

final class _EmployeeResolutionOutcome {
  const _EmployeeResolutionOutcome.resolved(this.employee)
    : rejected = false,
      userExcluded = false;

  const _EmployeeResolutionOutcome.rejected()
    : employee = null,
      rejected = true,
      userExcluded = false;

  const _EmployeeResolutionOutcome.userExcluded()
    : employee = null,
      rejected = false,
      userExcluded = true;

  final Employee? employee;
  final bool rejected;
  final bool userExcluded;
}

_RosterIndex _buildRosterIndex(
  RosterSnapshot roster,
  List<ValidationIssue> issues,
) {
  final employeesById = <String, Employee>{};
  final employeesByExternalId = <String, List<Employee>>{};
  final activeDirectNameCount = <String, int>{};
  final activeByNameKey = <String, Map<String, Employee>>{};
  final inactiveByNameKey = <String, Map<String, Employee>>{};

  for (final employee in roster.employees) {
    employeesById[employee.id] = employee;

    final externalId = employee.externalId?.trim();
    if (externalId != null && externalId.isNotEmpty) {
      employeesByExternalId
          .putIfAbsent(externalId, () => <Employee>[])
          .add(employee);
    }

    final key = employee.nameKey;
    if (employee.isActive) {
      activeDirectNameCount[key] = (activeDirectNameCount[key] ?? 0) + 1;
      activeByNameKey.putIfAbsent(
        key,
        () => <String, Employee>{},
      )[employee.id] = employee;
    } else {
      inactiveByNameKey.putIfAbsent(
        key,
        () => <String, Employee>{},
      )[employee.id] = employee;
    }
  }

  // Every employee a key can reach: active direct names plus alias targets.
  // More than one distinct target (or two active employees with the same
  // name) makes the key ambiguous, which covers duplicate names, a name
  // colliding with another employee's alias, and an alias shared by two
  // employees.
  final targetsByKey = <String, Set<String>>{};
  for (final employee in roster.employees) {
    if (employee.isActive) {
      targetsByKey
          .putIfAbsent(employee.nameKey, () => <String>{})
          .add(employee.id);
    }
  }
  for (final alias in roster.aliases) {
    final key = alias.aliasKey;
    targetsByKey.putIfAbsent(key, () => <String>{}).add(alias.employeeId);
    final target = employeesById[alias.employeeId];
    if (target != null) {
      if (target.isActive) {
        activeByNameKey.putIfAbsent(
          key,
          () => <String, Employee>{},
        )[target.id] = target;
      } else {
        inactiveByNameKey.putIfAbsent(
          key,
          () => <String, Employee>{},
        )[target.id] = target;
      }
    }
  }

  final sortedKeys = targetsByKey.keys.toList()..sort();
  for (final key in sortedKeys) {
    final targets = targetsByKey[key]!;
    final activeCount = activeDirectNameCount[key] ?? 0;
    if (targets.length < 2 && activeCount < 2) {
      continue;
    }
    issues.add(
      ValidationIssue(
        id: 'ambiguousEmployeeMatch:roster:$key',
        code: ValidationIssueCode.ambiguousEmployeeMatch,
        severity: IssueSeverity.blocking,
        params: <String, String>{
          'scope': 'roster',
          'key': key,
          'matchCount':
              '${activeCount > targets.length ? activeCount : targets.length}',
          'candidateEmployeeIds': (targets.toList()..sort()).join(','),
        },
      ),
    );
  }

  return _RosterIndex(
    employeesById: employeesById,
    employeesByExternalId: employeesByExternalId,
    activeByNameKey: activeByNameKey,
    inactiveByNameKey: inactiveByNameKey,
  );
}

/// Blocks (A-010) every employee whose total over [approvedSales] (after all
/// confirmations and exclusions) is below zero, so zero-sale employees always
/// share the last rank. The user must exclude rows with a reason to proceed.
void _addNegativeEmployeeTotalIssues(
  List<ApprovedSale> approvedSales,
  List<ValidationIssue> issues,
) {
  final totals = <String, Money>{};
  for (final sale in approvedSales) {
    totals[sale.employeeId] =
        (totals[sale.employeeId] ?? Money.zero) + sale.amount;
  }
  final negativeIds = totals.keys.where((id) => totals[id]!.isNegative).toList()
    ..sort();
  for (final employeeId in negativeIds) {
    issues.add(
      ValidationIssue(
        id: 'negativeEmployeeTotal:$employeeId',
        code: ValidationIssueCode.negativeEmployeeTotal,
        severity: IssueSeverity.blocking,
        params: <String, String>{'employeeId': employeeId},
      ),
    );
  }
}

/// Adds one blocking `invalidRowStructure` issue per repeated row index
/// (across all sheets, so row-scoped issue IDs stay unique) and returns
/// whether any was found. The location is the first repeat.
bool _addDuplicateRowIndexIssues(
  List<RawSaleRow> rows,
  List<ValidationIssue> issues,
) {
  final seen = <int>{};
  final firstRepeat = <int, RawSaleRow>{};
  for (final row in rows) {
    if (!seen.add(row.rowIndex)) {
      firstRepeat.putIfAbsent(row.rowIndex, () => row);
    }
  }
  final sortedIndices = firstRepeat.keys.toList()..sort();
  for (final rowIndex in sortedIndices) {
    final row = firstRepeat[rowIndex]!;
    issues.add(
      ValidationIssue(
        id: 'invalidRowStructure:duplicateRowIndex:$rowIndex',
        code: ValidationIssueCode.invalidRowStructure,
        severity: IssueSeverity.blocking,
        location: row.location,
        rowIndex: rowIndex,
        params: <String, String>{
          'reason': 'duplicateRowIndex',
          'sheet': row.location.sheet,
          'rowIndex': '$rowIndex',
        },
      ),
    );
  }
  return firstRepeat.isNotEmpty;
}

void _collectStructuralIssues(
  StructuralFlags flags,
  RatingSettings settings,
  List<ValidationIssue> issues,
) {
  if (flags.hiddenSheets.isNotEmpty ||
      flags.hiddenRows.isNotEmpty ||
      flags.hiddenColumns.isNotEmpty) {
    issues.add(
      _makeConfirmableIssue(
        id: 'hiddenStructure:global',
        code: ValidationIssueCode.hiddenStructure,
        settings: settings,
        params: <String, String>{
          'hiddenSheetCount': '${flags.hiddenSheets.length}',
          'hiddenRowCount': '${flags.hiddenRows.length}',
          'hiddenColumnCount': '${flags.hiddenColumns.length}',
          if (flags.hiddenSheets.isNotEmpty)
            'hiddenSheets': flags.hiddenSheets.join(', '),
          if (flags.hiddenColumns.isNotEmpty)
            'hiddenColumns': flags.hiddenColumns.join(', '),
        },
      ),
    );
  }

  if (flags.activeFilters || flags.mergedCellsInData) {
    issues.add(
      _makeConfirmableIssue(
        id: 'activeFilterOrMergedCells:global',
        code: ValidationIssueCode.activeFilterOrMergedCells,
        settings: settings,
        params: <String, String>{
          'activeFilters': '${flags.activeFilters}',
          'mergedCellsInData': '${flags.mergedCellsInData}',
        },
      ),
    );
  }

  if (flags.missingStatusColumn) {
    issues.add(
      _makeConfirmableIssue(
        id: 'missingStatusColumn:global',
        code: ValidationIssueCode.missingStatusColumn,
        settings: settings,
      ),
    );
  }
}

Money? _validateTotalRow(
  RawSaleRow row,
  Money? currentTotal,
  List<ValidationIssue> issues,
) {
  if (row.hasUncachedFormula) {
    issues.add(
      ValidationIssue(
        id: 'uncachedFormula:row:${row.rowIndex}',
        code: ValidationIssueCode.uncachedFormula,
        severity: IssueSeverity.blocking,
        location: row.location,
        rowIndex: row.rowIndex,
      ),
    );
    return currentTotal;
  }
  final amount = row.amount;
  if (amount == null) {
    issues.add(
      ValidationIssue(
        id: 'unparseableAmount:row:${row.rowIndex}',
        code: ValidationIssueCode.unparseableAmount,
        severity: IssueSeverity.blocking,
        location: row.location,
        rowIndex: row.rowIndex,
        params: <String, String>{
          if (row.parseFailureCode != null)
            'parseFailureCode': row.parseFailureCode!.name,
        },
      ),
    );
    return currentTotal;
  }
  if (currentTotal == null) {
    return amount;
  }
  if (amount != currentTotal) {
    issues.add(
      ValidationIssue(
        id: 'totalRowMismatch:row:${row.rowIndex}',
        code: ValidationIssueCode.totalRowMismatch,
        severity: IssueSeverity.blocking,
        location: row.location,
        rowIndex: row.rowIndex,
        params: <String, String>{
          'expected': currentTotal.toCanonicalString(),
          'actual': amount.toCanonicalString(),
        },
      ),
    );
  }
  return currentTotal;
}

void _emitInvalidStructureIssue(RawSaleRow row, List<ValidationIssue> issues) {
  if (row.hasUncachedFormula) {
    issues.add(
      ValidationIssue(
        id: 'uncachedFormula:row:${row.rowIndex}',
        code: ValidationIssueCode.uncachedFormula,
        severity: IssueSeverity.blocking,
        location: row.location,
        rowIndex: row.rowIndex,
      ),
    );
    return;
  }
  if (row.parseFailureCode != null) {
    issues.add(
      ValidationIssue(
        id: 'unparseableAmount:row:${row.rowIndex}',
        code: ValidationIssueCode.unparseableAmount,
        severity: IssueSeverity.blocking,
        location: row.location,
        rowIndex: row.rowIndex,
        params: <String, String>{
          'parseFailureCode': row.parseFailureCode!.name,
        },
      ),
    );
    return;
  }
  issues.add(
    ValidationIssue(
      id: 'invalidRowStructure:row:${row.rowIndex}',
      code: ValidationIssueCode.invalidRowStructure,
      severity: IssueSeverity.blocking,
      location: row.location,
      rowIndex: row.rowIndex,
    ),
  );
}

_EmployeeResolutionOutcome _resolveEmployee({
  required RawSaleRow row,
  required Money amount,
  required _RosterIndex rosterIndex,
  required RatingSettings settings,
  required List<ValidationIssue> issues,
}) {
  Employee? resolved;
  final trimmedExternalId = row.employeeExternalId?.trim();
  final hasExternalId =
      trimmedExternalId != null && trimmedExternalId.isNotEmpty;

  String? normalizedName;
  String? nameKey;

  if (hasExternalId) {
    final matches =
        rosterIndex.employeesByExternalId[trimmedExternalId] ??
        const <Employee>[];
    if (matches.length > 1) {
      return _resolveAmbiguous(
        row: row,
        amount: amount,
        candidates: matches,
        scopeParams: <String, String>{
          'scope': 'externalId',
          'externalId': trimmedExternalId,
        },
        settings: settings,
        issues: issues,
      );
    }
    if (matches.length == 1) {
      resolved = matches.single;
    }
  } else {
    normalizedName = normalizeDisplayName(row.employeeName ?? '');
    if (normalizedName.isEmpty) {
      issues.add(
        ValidationIssue(
          id: 'missingEmployeeName:row:${row.rowIndex}',
          code: ValidationIssueCode.missingEmployeeName,
          severity: IssueSeverity.blocking,
          location: row.location,
          rowIndex: row.rowIndex,
        ),
      );
      return const _EmployeeResolutionOutcome.rejected();
    }
    if (isDisplayNameTooLong(normalizedName)) {
      issues.add(
        ValidationIssue(
          id: 'employeeNameTooLong:row:${row.rowIndex}',
          code: ValidationIssueCode.employeeNameTooLong,
          severity: IssueSeverity.blocking,
          location: row.location,
          rowIndex: row.rowIndex,
          params: <String, String>{
            'length': '${normalizedName.runes.length}',
            'maxLength': '$maxEmployeeNameLength',
          },
        ),
      );
      return const _EmployeeResolutionOutcome.rejected();
    }

    nameKey = buildNameKey(normalizedName);
    final activeMatches =
        rosterIndex.activeByNameKey[nameKey]?.values.toList() ??
        const <Employee>[];
    if (activeMatches.length > 1) {
      return _resolveAmbiguous(
        row: row,
        amount: amount,
        candidates: activeMatches,
        scopeParams: <String, String>{'scope': 'nameKey', 'key': nameKey},
        settings: settings,
        issues: issues,
      );
    }
    if (activeMatches.length == 1) {
      resolved = activeMatches.single;
    } else {
      final inactiveMatches =
          rosterIndex.inactiveByNameKey[nameKey]?.values.toList() ??
          const <Employee>[];
      if (inactiveMatches.length > 1) {
        return _resolveAmbiguous(
          row: row,
          amount: amount,
          candidates: inactiveMatches,
          scopeParams: <String, String>{'scope': 'nameKey', 'key': nameKey},
          settings: settings,
          issues: issues,
        );
      }
      if (inactiveMatches.length == 1) {
        resolved = inactiveMatches.single;
      }
    }
  }

  if (resolved != null) {
    return _EmployeeResolutionOutcome.resolved(resolved);
  }

  final unresolvedIssueId = 'unresolvedEmployee:row:${row.rowIndex}';
  final resolution = settings.resolutions[unresolvedIssueId];
  if (_isExclusionResolution(resolution)) {
    issues.add(_userExcludedIssue(row, unresolvedIssueId, amount));
    return const _EmployeeResolutionOutcome.userExcluded();
  }

  final params = <String, String>{
    'row': '${row.rowIndex}',
    'amount': amount.toCanonicalString(),
    if (hasExternalId) 'externalId': trimmedExternalId,
    'normalizedName': ?normalizedName,
    'nameKey': ?nameKey,
  };

  final mapped = _validMappingTarget(resolution, rosterIndex.employeesById);
  if (mapped != null) {
    issues.add(
      _mappedTraceIssue(
        unresolvedIssueId,
        ValidationIssueCode.unresolvedEmployee,
        row,
        params,
        mapped,
      ),
    );
    return _EmployeeResolutionOutcome.resolved(mapped);
  }

  issues.add(
    ValidationIssue(
      id: unresolvedIssueId,
      code: ValidationIssueCode.unresolvedEmployee,
      severity: IssueSeverity.blocking,
      location: row.location,
      rowIndex: row.rowIndex,
      params: params,
    ),
  );
  return const _EmployeeResolutionOutcome.rejected();
}

/// Handles a row whose name or external ID matched several [candidates].
///
/// Blocking unless resolved like an unresolved name: excluded with a reason,
/// or mapped (with a reason) to one of the [candidates].
_EmployeeResolutionOutcome _resolveAmbiguous({
  required RawSaleRow row,
  required Money amount,
  required List<Employee> candidates,
  required Map<String, String> scopeParams,
  required RatingSettings settings,
  required List<ValidationIssue> issues,
}) {
  final issueId = 'ambiguousEmployeeMatch:row:${row.rowIndex}';
  final candidateIds = candidates.map((e) => e.id).toList()..sort();
  final params = <String, String>{
    ...scopeParams,
    'matchCount': '${candidates.length}',
    'candidateEmployeeIds': candidateIds.join(','),
  };
  final resolution = settings.resolutions[issueId];
  if (_isExclusionResolution(resolution)) {
    issues.add(_userExcludedIssue(row, issueId, amount));
    return const _EmployeeResolutionOutcome.userExcluded();
  }
  final mapped = _validMappingTarget(resolution, <String, Employee>{
    for (final candidate in candidates) candidate.id: candidate,
  });
  if (mapped != null) {
    issues.add(
      _mappedTraceIssue(
        issueId,
        ValidationIssueCode.ambiguousEmployeeMatch,
        row,
        params,
        mapped,
      ),
    );
    return _EmployeeResolutionOutcome.resolved(mapped);
  }
  issues.add(
    ValidationIssue(
      id: issueId,
      code: ValidationIssueCode.ambiguousEmployeeMatch,
      severity: IssueSeverity.blocking,
      location: row.location,
      rowIndex: row.rowIndex,
      params: params,
    ),
  );
  return const _EmployeeResolutionOutcome.rejected();
}

ValidationIssue _userExcludedIssue(
  RawSaleRow row,
  String sourceIssueId,
  Money amount,
) => ValidationIssue(
  id: 'userExcludedRow:row:${row.rowIndex}',
  code: ValidationIssueCode.userExcludedRow,
  severity: IssueSeverity.needsConfirmation,
  location: row.location,
  rowIndex: row.rowIndex,
  isResolved: true,
  params: <String, String>{
    'sourceIssueId': sourceIssueId,
    'amount': amount.toCanonicalString(),
  },
);

/// Returns the employee a manual mapping points to, or `null` when the
/// mapping is not valid (D-021): it must be confirmed, carry a non-empty
/// reason, and name an employee present in [allowed].
Employee? _validMappingTarget(
  IssueResolution? resolution,
  Map<String, Employee> allowed,
) {
  if (resolution == null ||
      !resolution.confirmed ||
      resolution.mappedEmployeeId == null ||
      resolution.reason.trim().isEmpty) {
    return null;
  }
  return allowed[resolution.mappedEmployeeId!];
}

/// Keeps a resolved manual mapping visible in the result so the decision is
/// auditable. It is a resolved confirmation, never a blocking issue, because
/// blocking means "no override". The reason stays in the caller's
/// [IssueResolution] keyed by the same issue ID.
ValidationIssue _mappedTraceIssue(
  String issueId,
  ValidationIssueCode code,
  RawSaleRow row,
  Map<String, String> params,
  Employee mapped,
) {
  return ValidationIssue(
    id: issueId,
    code: code,
    severity: IssueSeverity.needsConfirmation,
    location: row.location,
    rowIndex: row.rowIndex,
    isResolved: true,
    params: <String, String>{
      ...params,
      'resolution': 'mapped',
      'mappedEmployeeId': mapped.id,
    },
  );
}

ValidationIssue _makeConfirmableIssue({
  required String id,
  required ValidationIssueCode code,
  required RatingSettings settings,
  CellLocation? location,
  int? rowIndex,
  Map<String, String> params = const <String, String>{},
}) {
  return ValidationIssue(
    id: id,
    code: code,
    severity: IssueSeverity.needsConfirmation,
    location: location,
    rowIndex: rowIndex,
    params: params,
    isResolved: _isConfirmedWithReason(settings, id),
  );
}

bool _isConfirmedWithReason(RatingSettings settings, String issueId) {
  final resolution = settings.resolutions[issueId];
  return resolution != null &&
      resolution.confirmed &&
      resolution.reason.trim().isNotEmpty;
}

bool _isExclusionResolution(IssueResolution? resolution) =>
    resolution != null &&
    resolution.excludeRow &&
    resolution.confirmed &&
    resolution.reason.trim().isNotEmpty;
