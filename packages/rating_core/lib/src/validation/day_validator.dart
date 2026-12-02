import '../domain/employee.dart';
import '../domain/local_date.dart';
import '../domain/ranking_result.dart';
import '../domain/rating_settings.dart';
import '../domain/sale_row.dart';
import '../domain/validation_issue.dart';
import '../money/money.dart';
import '../names/name_normalizer.dart';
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

  // e. Status filtering on date-matched rows.
  var excludedStatusCount = 0;
  final statusExclusionCounts = <String, int>{};
  final statusApprovedRows = <_StatusApprovedRow>[];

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
    final statusLabel = (row.status ?? '').trim().toLowerCase();
    if (!settings.approvedStatuses.contains(statusLabel)) {
      excludedStatusCount++;
      statusExclusionCounts[statusLabel] =
          (statusExclusionCounts[statusLabel] ?? 0) + 1;
      continue;
    }
    statusApprovedRows.add(
      _StatusApprovedRow(row: row, normalizedStatus: statusLabel),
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
  );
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

  final aliasTargetsByKey = <String, Set<String>>{};
  for (final alias in roster.aliases) {
    final key = alias.aliasKey;
    aliasTargetsByKey.putIfAbsent(key, () => <String>{}).add(alias.employeeId);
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

  final ambiguousKeys = <String>{};
  for (final entry in activeDirectNameCount.entries) {
    if (entry.value > 1) {
      ambiguousKeys.add(entry.key);
    }
  }
  for (final entry in aliasTargetsByKey.entries) {
    if (entry.value.length > 1) {
      ambiguousKeys.add(entry.key);
    }
  }

  final sortedKeys = ambiguousKeys.toList()..sort();
  for (final key in sortedKeys) {
    final activeCount = activeDirectNameCount[key] ?? 0;
    final aliasCount = aliasTargetsByKey[key]?.length ?? 0;
    issues.add(
      ValidationIssue(
        id: 'ambiguousEmployeeMatch:roster:$key',
        code: ValidationIssueCode.ambiguousEmployeeMatch,
        severity: IssueSeverity.blocking,
        params: <String, String>{
          'scope': 'roster',
          'key': key,
          'matchCount':
              '${activeCount > aliasCount ? activeCount : aliasCount}',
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
      issues.add(
        ValidationIssue(
          id: 'ambiguousEmployeeMatch:row:${row.rowIndex}',
          code: ValidationIssueCode.ambiguousEmployeeMatch,
          severity: IssueSeverity.blocking,
          location: row.location,
          rowIndex: row.rowIndex,
          params: <String, String>{
            'scope': 'externalId',
            'externalId': trimmedExternalId,
            'matchCount': '${matches.length}',
          },
        ),
      );
      return const _EmployeeResolutionOutcome.rejected();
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
      issues.add(
        ValidationIssue(
          id: 'ambiguousEmployeeMatch:row:${row.rowIndex}',
          code: ValidationIssueCode.ambiguousEmployeeMatch,
          severity: IssueSeverity.blocking,
          location: row.location,
          rowIndex: row.rowIndex,
          params: <String, String>{
            'scope': 'nameKey',
            'key': nameKey,
            'matchCount': '${activeMatches.length}',
          },
        ),
      );
      return const _EmployeeResolutionOutcome.rejected();
    }
    if (activeMatches.length == 1) {
      resolved = activeMatches.single;
    } else {
      final inactiveMatches =
          rosterIndex.inactiveByNameKey[nameKey]?.values.toList() ??
          const <Employee>[];
      if (inactiveMatches.length > 1) {
        issues.add(
          ValidationIssue(
            id: 'ambiguousEmployeeMatch:row:${row.rowIndex}',
            code: ValidationIssueCode.ambiguousEmployeeMatch,
            severity: IssueSeverity.blocking,
            location: row.location,
            rowIndex: row.rowIndex,
            params: <String, String>{
              'scope': 'nameKey',
              'key': nameKey,
              'matchCount': '${inactiveMatches.length}',
            },
          ),
        );
        return const _EmployeeResolutionOutcome.rejected();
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
    issues.add(
      ValidationIssue(
        id: 'userExcludedRow:row:${row.rowIndex}',
        code: ValidationIssueCode.userExcludedRow,
        severity: IssueSeverity.needsConfirmation,
        location: row.location,
        rowIndex: row.rowIndex,
        isResolved: true,
        params: <String, String>{
          'sourceIssueId': unresolvedIssueId,
          'amount': amount.toCanonicalString(),
        },
      ),
    );
    return const _EmployeeResolutionOutcome.userExcluded();
  }

  if (resolution != null &&
      resolution.confirmed &&
      resolution.mappedEmployeeId != null) {
    final mapped = rosterIndex.employeesById[resolution.mappedEmployeeId!];
    if (mapped != null) {
      return _EmployeeResolutionOutcome.resolved(mapped);
    }
  }

  issues.add(
    ValidationIssue(
      id: unresolvedIssueId,
      code: ValidationIssueCode.unresolvedEmployee,
      severity: IssueSeverity.blocking,
      location: row.location,
      rowIndex: row.rowIndex,
      params: <String, String>{
        'row': '${row.rowIndex}',
        'amount': amount.toCanonicalString(),
        if (hasExternalId) 'externalId': trimmedExternalId,
        'normalizedName': ?normalizedName,
        'nameKey': ?nameKey,
      },
    ),
  );
  return const _EmployeeResolutionOutcome.rejected();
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
