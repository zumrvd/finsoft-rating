import 'package:rating_core/rating_core.dart';
import 'package:test/test.dart';

void main() {
  group('Result', () {
    test('Ok and Err helpers, equality, and when', () {
      const Result<int, String> success = Ok<int, String>(42);
      const Result<int, String> failure = Err<int, String>('bad_input');

      expect(success.isOk, isTrue);
      expect(success.isErr, isFalse);
      expect(failure.isOk, isFalse);
      expect(failure.isErr, isTrue);

      expect(success.when(ok: (v) => 'ok:$v', err: (e) => 'err:$e'), 'ok:42');
      expect(
        failure.when(ok: (v) => 'ok:$v', err: (e) => 'err:$e'),
        'err:bad_input',
      );

      expect(success, equals(const Ok<int, String>(42)));
      expect(success.hashCode, equals(const Ok<int, String>(42).hashCode));
      expect(success == Ok<int, String>(int.parse('42')), isTrue);
      expect(success == Ok<int, String>(int.parse('99')), isFalse);
      expect(success == failure, isFalse);
      expect(success.toString(), 'Ok(42)');

      expect(failure, equals(const Err<int, String>('bad_input')));
      expect(
        failure.hashCode,
        equals(const Err<int, String>('bad_input').hashCode),
      );
      expect(failure == Err<int, String>('bad_${'input'}'), isTrue);
      expect(failure == const Err<int, String>('other'), isFalse);
      expect(failure == success, isFalse);
      expect(failure.toString(), 'Err(bad_input)');
    });
  });

  group('Employee, EmployeeAlias, and RosterSnapshot', () {
    test(
      'normalizes names, computes nameKey/aliasKey, and validates fields',
      () {
        final employee = Employee(
          id: 'emp-1',
          fullName: '  İlkin\u200B  Quliyev  ',
          externalId: 'EXT-001',
          isActive: true,
        );
        expect(employee.fullName, 'İlkin Quliyev');
        expect(employee.nameKey, 'ilkin quliyev');
        expect(employee.externalId, 'EXT-001');
        expect(employee.isActive, isTrue);
        expect(
          employee,
          equals(
            Employee(
              id: 'emp-1',
              fullName: 'İlkin Quliyev',
              externalId: 'EXT-001',
              isActive: true,
            ),
          ),
        );
        expect(
          employee.hashCode,
          equals(
            Employee(
              id: 'emp-1',
              fullName: 'İlkin Quliyev',
              externalId: 'EXT-001',
              isActive: true,
            ).hashCode,
          ),
        );
        expect(employee.toString(), contains('emp-1'));

        final alias = EmployeeAlias(
          id: 'alias-1',
          employeeId: 'emp-1',
          aliasName: '  ILKIN   QULIYEV ',
        );
        expect(alias.aliasName, 'ILKIN QULIYEV');
        expect(alias.aliasKey, 'ilkin quliyev');
        expect(
          alias,
          equals(
            EmployeeAlias(
              id: 'alias-1',
              employeeId: 'emp-1',
              aliasName: 'ILKIN QULIYEV',
            ),
          ),
        );
        expect(
          alias.hashCode,
          equals(
            EmployeeAlias(
              id: 'alias-1',
              employeeId: 'emp-1',
              aliasName: 'ILKIN QULIYEV',
            ).hashCode,
          ),
        );
        expect(alias.toString(), contains('alias-1'));

        expect(
          () => Employee(id: '  ', fullName: 'Aysel Vəliyeva', isActive: true),
          throwsArgumentError,
        );
        expect(
          () => Employee(id: 'emp-2', fullName: ' \u200B ', isActive: true),
          throwsArgumentError,
        );
        expect(
          () => Employee(
            id: 'emp-3',
            fullName: 'A' * (maxEmployeeNameLength + 1),
            isActive: true,
          ),
          throwsArgumentError,
        );
        expect(
          () => EmployeeAlias(id: '', employeeId: 'emp-1', aliasName: 'Test'),
          throwsArgumentError,
        );
        expect(
          () => EmployeeAlias(id: 'a-1', employeeId: ' ', aliasName: 'Test'),
          throwsArgumentError,
        );
        expect(
          () => EmployeeAlias(id: 'a-1', employeeId: 'emp-1', aliasName: '  '),
          throwsArgumentError,
        );
      },
    );

    test('RosterSnapshot wraps employees and aliases as unmodifiable', () {
      final employees = <Employee>[
        Employee(id: 'emp-1', fullName: 'Aysel Məmmədova', isActive: true),
      ];
      final aliases = <EmployeeAlias>[
        EmployeeAlias(
          id: 'alias-1',
          employeeId: 'emp-1',
          aliasName: 'Aysel Mammadova',
        ),
      ];
      final roster = RosterSnapshot(employees: employees, aliases: aliases);

      employees.clear();
      aliases.clear();
      expect(roster.employees, hasLength(1));
      expect(roster.aliases, hasLength(1));
      expect(
        () => roster.employees.add(
          Employee(id: 'emp-2', fullName: 'Orxan Əliyev', isActive: true),
        ),
        throwsUnsupportedError,
      );
      expect(
        () => roster.aliases.add(
          EmployeeAlias(id: 'alias-2', employeeId: 'emp-1', aliasName: 'Aysel'),
        ),
        throwsUnsupportedError,
      );
    });
  });

  group('CellLocation, RawSaleRow, StructuralFlags, and DayInput', () {
    test('validates 1-based coordinates and exposes unmodifiable lists', () {
      final loc = CellLocation(sheet: 'Sales', row: 2, column: 'C');
      expect(loc, equals(CellLocation(sheet: 'Sales', row: 2, column: 'C')));
      expect(
        loc.hashCode,
        equals(CellLocation(sheet: 'Sales', row: 2, column: 'C').hashCode),
      );
      expect(loc.toString(), 'CellLocation(sheet: Sales, row: 2, column: C)');
      expect(
        CellLocation(sheet: 'Sales', row: 3).toString(),
        'CellLocation(sheet: Sales, row: 3)',
      );
      expect(() => CellLocation(sheet: 'Sales', row: 0), throwsArgumentError);

      final row = RawSaleRow(
        rowIndex: 2,
        location: loc,
        kind: RowKind.data,
        date: LocalDate(2026, 12, 2),
        rawDateText: '2026-12-02',
        employeeName: 'Nigar Həsənova',
        employeeExternalId: 'E-10',
        saleId: 'S-100',
        status: 'approved',
        amount: Money.fromMinorUnits(125050),
        rawAmountText: '1250.50',
      );
      expect(row.hasUncachedFormula, isFalse);
      expect(row.amount, Money.fromMinorUnits(125050));
      expect(
        () => RawSaleRow(rowIndex: 0, location: loc, kind: RowKind.blank),
        throwsArgumentError,
      );

      final sheets = <String>['Hidden1'];
      final rows = <int>[5];
      final cols = <String>['D'];
      final flags = StructuralFlags(
        hiddenSheets: sheets,
        hiddenRows: rows,
        hiddenColumns: cols,
        activeFilters: true,
        mergedCellsInData: true,
        missingStatusColumn: true,
      );
      sheets.clear();
      rows.clear();
      cols.clear();
      expect(flags.hiddenSheets, ['Hidden1']);
      expect(flags.hiddenRows, [5]);
      expect(flags.hiddenColumns, ['D']);
      expect(() => flags.hiddenSheets.add('X'), throwsUnsupportedError);
      expect(() => flags.hiddenRows.add(6), throwsUnsupportedError);
      expect(() => flags.hiddenColumns.add('E'), throwsUnsupportedError);

      final rawRows = <RawSaleRow>[row];
      final day = DayInput(
        selectedDate: LocalDate(2026, 12, 2),
        rows: rawRows,
        structuralFlags: flags,
        sourceSha256: 'abc123',
      );
      rawRows.clear();
      expect(day.rows, hasLength(1));
      expect(day.selectedDate, LocalDate(2026, 12, 2));
      expect(day.sourceSha256, 'abc123');
      expect(() => day.rows.add(row), throwsUnsupportedError);

      final emptyDay = DayInput();
      expect(emptyDay.rows, isEmpty);
      expect(emptyDay.structuralFlags.activeFilters, isFalse);
    });
  });

  group('ValidationIssue, IssueResolution, and RatingSettings', () {
    test('ValidationIssue enforces id/rowIndex and isolates params', () {
      final params = <String, String>{
        'employeeId': 'emp-1',
        'amount': '1250.50',
      };
      final issue = ValidationIssue(
        id: 'iss-1',
        code: ValidationIssueCode.overRowCeiling,
        severity: IssueSeverity.needsConfirmation,
        location: CellLocation(sheet: 'Sales', row: 4, column: 'D'),
        params: params,
        rowIndex: 4,
      );
      params['extra'] = 'mutated';

      expect(issue.params, {'employeeId': 'emp-1', 'amount': '1250.50'});
      expect(issue.isResolved, isFalse);
      expect(() => issue.params['amount'] = '0.00', throwsUnsupportedError);
      expect(
        () => ValidationIssue(
          id: ' ',
          code: ValidationIssueCode.emptyDataFile,
          severity: IssueSeverity.needsConfirmation,
        ),
        throwsArgumentError,
      );
      expect(
        () => ValidationIssue(
          id: 'iss-2',
          code: ValidationIssueCode.emptyDataFile,
          severity: IssueSeverity.needsConfirmation,
          rowIndex: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => IssueResolution(issueId: ' ', confirmed: true),
        throwsArgumentError,
      );
    });

    test('RatingSettings normalizes statuses, validates ceiling/resolutions, '
        'and freezes collections', () {
      final defaults = RatingSettings();
      expect(defaults.approvedStatuses, {'approved'});
      expect(defaults.perRowCeiling, Money.fromMinorUnits(10000000));
      expect(defaults.flagZeroAmounts, isTrue);
      expect(defaults.tieBreakerMode, TieBreakerMode.azerbaijaniAlphabetThenId);
      expect(defaults.allowZeroSaleActiveEmployees, isTrue);
      expect(defaults.resolutions, isEmpty);

      final resolution = IssueResolution(
        issueId: 'iss-1',
        confirmed: true,
        reason: 'verified',
      );
      final statuses = <String>{'  APPROVED ', 'Tesdiq'};
      final resolutions = <String, IssueResolution>{'iss-1': resolution};
      final settings = RatingSettings(
        approvedStatuses: statuses,
        perRowCeiling: Money.fromMinorUnits(500000),
        resolutions: resolutions,
      );
      statuses.clear();
      resolutions.clear();

      expect(settings.approvedStatuses, {'approved', 'tesdiq'});
      expect(settings.resolutions.keys, ['iss-1']);
      expect(
        () => settings.approvedStatuses.add('other'),
        throwsUnsupportedError,
      );
      expect(
        () => settings.resolutions['iss-2'] = resolution,
        throwsUnsupportedError,
      );

      expect(
        () => RatingSettings(approvedStatuses: const <String>{}),
        throwsArgumentError,
      );
      expect(
        () => RatingSettings(approvedStatuses: const <String>{'   '}),
        throwsArgumentError,
      );
      expect(
        () => RatingSettings(perRowCeiling: Money.fromMinorUnits(-1)),
        throwsArgumentError,
      );
      expect(
        () => RatingSettings(
          resolutions: <String, IssueResolution>{'wrong-key': resolution},
        ),
        throwsArgumentError,
      );
    });
  });

  group('Accounting, ReconciliationReport, and RankingResult', () {
    test('RowAccounting.isBalanced verifies non-negative partition', () {
      const balanced = RowAccounting(
        rowsRead: 10,
        approvedCount: 4,
        excludedStatusCount: 2,
        excludedDateCount: 1,
        blankCount: 1,
        rejectedCount: 0,
        userExcludedCount: 1,
        totalRowCount: 1,
      );
      expect(balanced.isBalanced, isTrue);

      const mismatch = RowAccounting(
        rowsRead: 11,
        approvedCount: 4,
        excludedStatusCount: 2,
        excludedDateCount: 1,
        blankCount: 1,
        rejectedCount: 0,
        userExcludedCount: 1,
        totalRowCount: 1,
      );
      expect(mismatch.isBalanced, isFalse);

      const negativeCount = RowAccounting(
        rowsRead: 8,
        approvedCount: 4,
        excludedStatusCount: 2,
        excludedDateCount: 1,
        blankCount: 1,
        rejectedCount: -1,
        userExcludedCount: 1,
        totalRowCount: 0,
      );
      expect(negativeCount.isBalanced, isFalse);
    });

    test(
      'MoneyAccounting.isBalanced verifies exact minor-unit conservation',
      () {
        final balanced = MoneyAccounting(
          approvedInputSum: Money.fromMinorUnits(15000),
          rankingTotalSum: Money.fromMinorUnits(12000),
          userExcludedSum: Money.fromMinorUnits(3000),
          fileReportedTotal: Money.fromMinorUnits(15000),
        );
        expect(balanced.isBalanced, isTrue);

        final mismatch = MoneyAccounting(
          approvedInputSum: Money.fromMinorUnits(15000),
          rankingTotalSum: Money.fromMinorUnits(12000),
          userExcludedSum: Money.fromMinorUnits(2999),
        );
        expect(mismatch.isBalanced, isFalse);
      },
    );

    test(
      'ReconciliationReport.allPassed handles fileTotalMatched variants',
      () {
        const rowsOk = RowAccounting(
          rowsRead: 2,
          approvedCount: 2,
          excludedStatusCount: 0,
          excludedDateCount: 0,
          blankCount: 0,
          rejectedCount: 0,
          userExcludedCount: 0,
          totalRowCount: 0,
        );
        final moneyOk = MoneyAccounting(
          approvedInputSum: Money.fromMinorUnits(2000),
          rankingTotalSum: Money.fromMinorUnits(2000),
          userExcludedSum: Money.zero,
        );

        expect(
          ReconciliationReport(
            rowAccounting: rowsOk,
            moneyAccounting: moneyOk,
            dualPathMatched: true,
            invariantsPassed: true,
            fileTotalMatched: null,
          ).allPassed,
          isTrue,
        );
        expect(
          ReconciliationReport(
            rowAccounting: rowsOk,
            moneyAccounting: moneyOk,
            dualPathMatched: true,
            invariantsPassed: true,
            fileTotalMatched: true,
          ).allPassed,
          isTrue,
        );
        expect(
          ReconciliationReport(
            rowAccounting: rowsOk,
            moneyAccounting: moneyOk,
            dualPathMatched: true,
            invariantsPassed: true,
            fileTotalMatched: false,
          ).allPassed,
          isFalse,
        );
        expect(
          ReconciliationReport(
            rowAccounting: rowsOk,
            moneyAccounting: moneyOk,
            dualPathMatched: false,
            invariantsPassed: true,
            fileTotalMatched: true,
          ).allPassed,
          isFalse,
        );
        expect(
          ReconciliationReport(
            rowAccounting: rowsOk,
            moneyAccounting: moneyOk,
            dualPathMatched: true,
            invariantsPassed: false,
            fileTotalMatched: true,
          ).allPassed,
          isFalse,
        );
      },
    );

    test('RankingResult.canExport and unmodifiable collections', () {
      final rankedRow = RankedEmployeeRow(
        rank: 1,
        employeeId: 'emp-1',
        displayName: 'Tural Rəhimov',
        total: Money.fromMinorUnits(2000),
        approvedRowCount: 2,
        isActive: true,
      );
      expect(
        () => RankedEmployeeRow(
          rank: 0,
          employeeId: 'emp-1',
          displayName: 'Tural',
          total: Money.zero,
          approvedRowCount: 0,
          isActive: true,
        ),
        throwsArgumentError,
      );
      expect(
        () => RankedEmployeeRow(
          rank: 1,
          employeeId: ' ',
          displayName: 'Tural',
          total: Money.zero,
          approvedRowCount: 0,
          isActive: true,
        ),
        throwsArgumentError,
      );
      expect(
        () => RankedEmployeeRow(
          rank: 1,
          employeeId: 'emp-1',
          displayName: ' ',
          total: Money.zero,
          approvedRowCount: 0,
          isActive: true,
        ),
        throwsArgumentError,
      );
      expect(
        () => RankedEmployeeRow(
          rank: 1,
          employeeId: 'emp-1',
          displayName: 'Tural',
          total: Money.zero,
          approvedRowCount: -1,
          isActive: true,
        ),
        throwsArgumentError,
      );

      final reportOk = ReconciliationReport(
        rowAccounting: const RowAccounting(
          rowsRead: 2,
          approvedCount: 2,
          excludedStatusCount: 0,
          excludedDateCount: 0,
          blankCount: 0,
          rejectedCount: 0,
          userExcludedCount: 0,
          totalRowCount: 0,
        ),
        moneyAccounting: MoneyAccounting(
          approvedInputSum: Money.fromMinorUnits(2000),
          rankingTotalSum: Money.fromMinorUnits(2000),
          userExcludedSum: Money.zero,
        ),
        dualPathMatched: true,
        invariantsPassed: true,
      );

      final resolvedConfirm = ValidationIssue(
        id: 'iss-c',
        code: ValidationIssueCode.zeroAmount,
        severity: IssueSeverity.needsConfirmation,
        isResolved: true,
      );
      final unresolvedConfirm = ValidationIssue(
        id: 'iss-u',
        code: ValidationIssueCode.negativeAmount,
        severity: IssueSeverity.needsConfirmation,
        isResolved: false,
      );
      final blocking = ValidationIssue(
        id: 'iss-b',
        code: ValidationIssueCode.unresolvedEmployee,
        severity: IssueSeverity.blocking,
      );
      final info = ValidationIssue(
        id: 'iss-i',
        code: ValidationIssueCode.blankRowsIgnored,
        severity: IssueSeverity.info,
      );

      final rows = <RankedEmployeeRow>[rankedRow];
      final issues = <ValidationIssue>[resolvedConfirm, info];
      final exclusions = <String, int>{'pending': 1};

      final allowed = RankingResult(
        runDate: LocalDate(2026, 12, 2),
        rankedRows: rows,
        issues: issues,
        statusExclusionCounts: exclusions,
        reconciliation: reportOk,
      );
      rows.clear();
      issues.clear();
      exclusions.clear();

      expect(allowed.canExport, isTrue);
      expect(allowed.rankedRows, hasLength(1));
      expect(allowed.issues, hasLength(2));
      expect(allowed.statusExclusionCounts, {'pending': 1});
      expect(() => allowed.rankedRows.add(rankedRow), throwsUnsupportedError);
      expect(() => allowed.issues.add(info), throwsUnsupportedError);
      expect(
        () => allowed.statusExclusionCounts['draft'] = 2,
        throwsUnsupportedError,
      );

      expect(
        RankingResult(runDate: null, reconciliation: reportOk).canExport,
        isFalse,
      );
      expect(
        RankingResult(
          runDate: LocalDate(2026, 12, 2),
          reconciliation: null,
        ).canExport,
        isFalse,
      );
      expect(
        RankingResult(
          runDate: LocalDate(2026, 12, 2),
          issues: [blocking],
          reconciliation: reportOk,
        ).canExport,
        isFalse,
      );
      expect(
        RankingResult(
          runDate: LocalDate(2026, 12, 2),
          issues: [unresolvedConfirm],
          reconciliation: reportOk,
        ).canExport,
        isFalse,
      );
    });
  });
}
