import 'package:rating_core/rating_core.dart';
import 'package:test/test.dart';

void main() {
  final runDate = LocalDate(2026, 12, 2);

  CellLocation loc(int row, [String? col]) =>
      CellLocation(sheet: 'Satışlar', row: row, column: col);

  Employee activeEmp(String id, String name, {String? externalId}) =>
      Employee(id: id, fullName: name, externalId: externalId, isActive: true);

  Employee inactiveEmp(String id, String name, {String? externalId}) =>
      Employee(id: id, fullName: name, externalId: externalId, isActive: false);

  RawSaleRow dataRow({
    required int rowIndex,
    LocalDate? date,
    String? employeeName,
    String? employeeExternalId,
    String? status = 'Approved',
    Money? amount,
  }) => RawSaleRow(
    rowIndex: rowIndex,
    location: loc(rowIndex),
    kind: RowKind.data,
    date: date ?? runDate,
    employeeName: employeeName,
    employeeExternalId: employeeExternalId,
    status: status,
    amount: amount,
  );

  ApprovedSale approvedSale({
    required int rowIndex,
    required String employeeId,
    required int minorUnits,
  }) => ApprovedSale(
    rowIndex: rowIndex,
    location: loc(rowIndex),
    employeeId: employeeId,
    date: runDate,
    status: 'approved',
    amount: Money.fromMinorUnits(minorUnits),
  );

  RowAccounting balancedAccounting({
    required int approvedCount,
    int excludedStatusCount = 0,
    int excludedDateCount = 0,
    int blankCount = 0,
    int rejectedCount = 0,
    int userExcludedCount = 0,
    int totalRowCount = 0,
  }) => RowAccounting(
    rowsRead:
        approvedCount +
        excludedStatusCount +
        excludedDateCount +
        blankCount +
        rejectedCount +
        userExcludedCount +
        totalRowCount,
    approvedCount: approvedCount,
    excludedStatusCount: excludedStatusCount,
    excludedDateCount: excludedDateCount,
    blankCount: blankCount,
    rejectedCount: rejectedCount,
    userExcludedCount: userExcludedCount,
    totalRowCount: totalRowCount,
  );

  group('buildRanking with reconciliation', () {
    test(
      'passes all 5 checks and enables export when file total matches and user-excluded rows balance',
      () {
        final roster = RosterSnapshot(
          employees: <Employee>[
            activeEmp('e1', 'Nigar Əliyeva'),
            activeEmp('e2', 'Elçin Hüseynov'),
            activeEmp('e3', 'Aysel Məmmədova'),
          ],
        );
        final settings = RatingSettings(
          resolutions: <String, IssueResolution>{
            'negativeAmount:row:3': IssueResolution(
              issueId: 'negativeAmount:row:3',
              confirmed: true,
              reason: 'Duplicate credit note excluded by operator',
              excludeRow: true,
            ),
          },
        );
        final day = DayInput(
          rows: <RawSaleRow>[
            dataRow(
              rowIndex: 1,
              employeeName: 'Nigar Əliyeva',
              amount: Money.fromMinorUnits(150000),
            ),
            dataRow(
              rowIndex: 2,
              employeeName: 'Elçin Hüseynov',
              amount: Money.fromMinorUnits(80000),
            ),
            dataRow(
              rowIndex: 3,
              employeeName: 'Elçin Hüseynov',
              amount: Money.fromMinorUnits(-10000),
            ),
            RawSaleRow(
              rowIndex: 4,
              location: loc(4),
              kind: RowKind.totalOrSubtotal,
              amount: Money.fromMinorUnits(220000),
            ),
          ],
        );

        final result = buildRanking(day, roster, settings);

        expect(result.canExport, isTrue);
        expect(result.reconciliation, isNotNull);
        final report = result.reconciliation!;
        expect(report.allPassed, isTrue);
        expect(report.rowAccounting.isBalanced, isTrue);
        expect(report.moneyAccounting.isBalanced, isTrue);
        expect(
          report.moneyAccounting.approvedInputSum,
          Money.fromMinorUnits(220000),
        );
        expect(
          report.moneyAccounting.rankingTotalSum,
          Money.fromMinorUnits(230000),
        );
        expect(
          report.moneyAccounting.userExcludedSum,
          Money.fromMinorUnits(-10000),
        );
        expect(report.fileTotalMatched, isTrue);
        expect(report.dualPathMatched, isTrue);
        expect(report.invariantsPassed, isTrue);
      },
    );

    test(
      'fails closed with totalRowMismatch when workbook total disagrees with approvedInputSum',
      () {
        final roster = RosterSnapshot(
          employees: <Employee>[activeEmp('e1', 'Nigar Əliyeva')],
        );
        final day = DayInput(
          rows: <RawSaleRow>[
            dataRow(
              rowIndex: 1,
              employeeName: 'Nigar Əliyeva',
              amount: Money.fromMinorUnits(100000),
            ),
            RawSaleRow(
              rowIndex: 2,
              location: loc(2),
              kind: RowKind.totalOrSubtotal,
              amount: Money.fromMinorUnits(99999),
            ),
          ],
        );

        final result = buildRanking(day, roster, RatingSettings());

        expect(result.canExport, isFalse);
        expect(result.reconciliation, isNotNull);
        expect(result.reconciliation!.fileTotalMatched, isFalse);
        expect(result.reconciliation!.allPassed, isFalse);
        expect(
          result.issues.any(
            (issue) =>
                issue.id == 'totalRowMismatch:reconcile' &&
                issue.code == ValidationIssueCode.totalRowMismatch &&
                issue.severity == IssueSeverity.blocking,
          ),
          isTrue,
        );
      },
    );

    test(
      'empty day with active roster and selectedDate passes all reconciliation checks and gates export only on emptyDataFile confirmation',
      () {
        final roster = RosterSnapshot(
          employees: <Employee>[
            activeEmp('e1', 'Ülvi Cəfərov'),
            activeEmp('e2', 'Çinarə Babayeva'),
          ],
        );
        final day = DayInput(selectedDate: runDate, rows: const <RawSaleRow>[]);

        final unconfirmed = buildRanking(day, roster, RatingSettings());
        expect(unconfirmed.reconciliation, isNotNull);
        expect(unconfirmed.reconciliation!.allPassed, isTrue);
        expect(unconfirmed.canExport, isFalse);

        final confirmed = buildRanking(
          day,
          roster,
          RatingSettings(
            resolutions: <String, IssueResolution>{
              'emptyDataFile:global': IssueResolution(
                issueId: 'emptyDataFile:global',
                confirmed: true,
                reason: 'Confirmed zero-sales day',
              ),
            },
          ),
        );
        expect(confirmed.reconciliation!.allPassed, isTrue);
        expect(confirmed.canExport, isTrue);
        expect(confirmed.rankedRows, hasLength(2));
        expect(confirmed.rankedRows.every((r) => r.rank == 1), isTrue);
      },
    );
  });

  group('computeSortScanRanking', () {
    test(
      'aggregates non-contiguous rows, handles zero-sale toggle, inactive employees, and tie-breakers',
      () {
        final roster = RosterSnapshot(
          employees: <Employee>[
            activeEmp('emp-b', 'Şəfa Nəbiyeva'),
            activeEmp('emp-a', 'Şəfa Nəbiyeva'),
            activeEmp('emp-c', 'İlkin Rzayev'),
            activeEmp('emp-d', 'Aysel Məmmədova'),
            inactiveEmp('emp-in-sales', 'Ramin Əhmədov'),
            inactiveEmp('emp-in-zero', 'Orxan Həsənli'),
          ],
        );
        final validated = ValidatedDay(
          effectiveDate: runDate,
          approvedSales: <ApprovedSale>[
            approvedSale(rowIndex: 5, employeeId: 'emp-c', minorUnits: 20000),
            approvedSale(rowIndex: 1, employeeId: 'emp-b', minorUnits: 10000),
            approvedSale(rowIndex: 4, employeeId: 'emp-a', minorUnits: 15000),
            approvedSale(rowIndex: 2, employeeId: 'emp-b', minorUnits: 20000),
            approvedSale(rowIndex: 6, employeeId: 'emp-c', minorUnits: 10000),
            approvedSale(rowIndex: 3, employeeId: 'emp-a', minorUnits: 15000),
            approvedSale(
              rowIndex: 7,
              employeeId: 'emp-in-sales',
              minorUnits: 5000,
            ),
          ],
          fileReportedTotal: null,
          rowAccounting: balancedAccounting(approvedCount: 7),
          userExcludedAmount: Money.zero,
        );

        final withZeros = computeSortScanRanking(
          validated,
          roster,
          RatingSettings(allowZeroSaleActiveEmployees: true),
        );
        expect(
          withZeros
              .map(
                (r) => (
                  r.rank,
                  r.employeeId,
                  r.total.minorUnits,
                  r.approvedRowCount,
                ),
              )
              .toList(),
          <(int, String, int, int)>[
            (1, 'emp-c', 30000, 2),
            (1, 'emp-a', 30000, 2),
            (1, 'emp-b', 30000, 2),
            (4, 'emp-in-sales', 5000, 1),
            (5, 'emp-d', 0, 0),
          ],
        );
        expect(withZeros.any((r) => r.employeeId == 'emp-in-zero'), isFalse);

        final withoutZeros = computeSortScanRanking(
          validated,
          roster,
          RatingSettings(allowZeroSaleActiveEmployees: false),
        );
        expect(withoutZeros, hasLength(4));
        expect(withoutZeros.any((r) => r.employeeId == 'emp-d'), isFalse);
      },
    );

    test(
      'returns empty unmodifiable list on empty day without zero-sale actives',
      () {
        final roster = RosterSnapshot(
          employees: <Employee>[activeEmp('e1', 'Nigar Əliyeva')],
        );
        final validated = ValidatedDay(
          effectiveDate: runDate,
          approvedSales: const <ApprovedSale>[],
          fileReportedTotal: null,
          rowAccounting: balancedAccounting(approvedCount: 0),
          userExcludedAmount: Money.zero,
        );

        final rows = computeSortScanRanking(
          validated,
          roster,
          RatingSettings(allowZeroSaleActiveEmployees: false),
        );
        expect(rows, isEmpty);
      },
    );

    test(
      'throws ArgumentError when an ApprovedSale references unknown employeeId',
      () {
        final validated = ValidatedDay(
          effectiveDate: runDate,
          approvedSales: <ApprovedSale>[
            approvedSale(rowIndex: 1, employeeId: 'unknown', minorUnits: 1000),
          ],
          fileReportedTotal: null,
          rowAccounting: balancedAccounting(approvedCount: 1),
          userExcludedAmount: Money.zero,
        );

        expect(
          () => computeSortScanRanking(
            validated,
            RosterSnapshot(),
            RatingSettings(),
          ),
          throwsArgumentError,
        );
      },
    );
  });

  group('reconcileDay checks', () {
    test(
      'row accounting imbalance fails closed with reconciliationMismatch',
      () {
        final roster = RosterSnapshot(
          employees: <Employee>[activeEmp('e1', 'Nigar Əliyeva')],
        );
        final validated = ValidatedDay(
          effectiveDate: runDate,
          approvedSales: <ApprovedSale>[
            approvedSale(rowIndex: 1, employeeId: 'e1', minorUnits: 5000),
          ],
          fileReportedTotal: null,
          rowAccounting: const RowAccounting(
            rowsRead: 2,
            approvedCount: 1,
            excludedStatusCount: 0,
            excludedDateCount: 0,
            blankCount: 0,
            rejectedCount: 0,
            userExcludedCount: 0,
            totalRowCount: 0,
          ),
          userExcludedAmount: Money.zero,
        );
        final primary = computeGroupedRanking(
          validated,
          roster,
          RatingSettings(),
        );

        final outcome = reconcileDay(
          validated: validated,
          roster: roster,
          settings: RatingSettings(),
          primaryRows: primary,
        );

        expect(outcome.report.allPassed, isFalse);
        expect(outcome.report.rowAccounting.isBalanced, isFalse);
        expect(outcome.issues, hasLength(1));
        expect(
          outcome.issues.single.id,
          'reconciliationMismatch:rowAccounting',
        );
        expect(
          outcome.issues.single.code,
          ValidationIssueCode.reconciliationMismatch,
        );
        expect(outcome.issues.single.severity, IssueSeverity.blocking);
        expect(
          () => outcome.issues.add(outcome.issues.single),
          throwsUnsupportedError,
        );
      },
    );

    test(
      'money accounting imbalance fails closed with reconciliationMismatch',
      () {
        final roster = RosterSnapshot(
          employees: <Employee>[activeEmp('e1', 'Nigar Əliyeva')],
        );
        final validated = ValidatedDay(
          effectiveDate: runDate,
          approvedSales: <ApprovedSale>[
            approvedSale(rowIndex: 1, employeeId: 'e1', minorUnits: 5000),
          ],
          fileReportedTotal: null,
          rowAccounting: balancedAccounting(approvedCount: 1),
          userExcludedAmount: Money.zero,
        );
        final tamperedPrimary = <RankedEmployeeRow>[
          RankedEmployeeRow(
            rank: 1,
            employeeId: 'e1',
            displayName: 'Nigar Əliyeva',
            total: Money.fromMinorUnits(4999),
            approvedRowCount: 1,
            isActive: true,
          ),
        ];

        final outcome = reconcileDay(
          validated: validated,
          roster: roster,
          settings: RatingSettings(),
          primaryRows: tamperedPrimary,
          secondaryRowsOverride: tamperedPrimary,
        );

        expect(outcome.report.allPassed, isFalse);
        expect(outcome.report.moneyAccounting.isBalanced, isFalse);
        expect(
          outcome.issues.any(
            (i) =>
                i.id == 'reconciliationMismatch:moneyAccounting' &&
                i.code == ValidationIssueCode.reconciliationMismatch,
          ),
          isTrue,
        );
      },
    );

    test(
      'dual-path mismatch detects length and every field difference via secondaryRowsOverride',
      () {
        final roster = RosterSnapshot(
          employees: <Employee>[activeEmp('e1', 'Nigar Əliyeva')],
        );
        final validated = ValidatedDay(
          effectiveDate: runDate,
          approvedSales: <ApprovedSale>[
            approvedSale(rowIndex: 1, employeeId: 'e1', minorUnits: 5000),
          ],
          fileReportedTotal: null,
          rowAccounting: balancedAccounting(approvedCount: 1),
          userExcludedAmount: Money.zero,
        );
        final primary = computeGroupedRanking(
          validated,
          roster,
          RatingSettings(),
        );
        final base = primary.single;

        final mutations = <List<RankedEmployeeRow>>[
          const <RankedEmployeeRow>[],
          <RankedEmployeeRow>[
            RankedEmployeeRow(
              rank: 2,
              employeeId: base.employeeId,
              displayName: base.displayName,
              total: base.total,
              approvedRowCount: base.approvedRowCount,
              isActive: base.isActive,
            ),
          ],
          <RankedEmployeeRow>[
            RankedEmployeeRow(
              rank: base.rank,
              employeeId: 'other-id',
              displayName: base.displayName,
              total: base.total,
              approvedRowCount: base.approvedRowCount,
              isActive: base.isActive,
            ),
          ],
          <RankedEmployeeRow>[
            RankedEmployeeRow(
              rank: base.rank,
              employeeId: base.employeeId,
              displayName: 'Other Name',
              total: base.total,
              approvedRowCount: base.approvedRowCount,
              isActive: base.isActive,
            ),
          ],
          <RankedEmployeeRow>[
            RankedEmployeeRow(
              rank: base.rank,
              employeeId: base.employeeId,
              displayName: base.displayName,
              total: Money.fromMinorUnits(4999),
              approvedRowCount: base.approvedRowCount,
              isActive: base.isActive,
            ),
          ],
          <RankedEmployeeRow>[
            RankedEmployeeRow(
              rank: base.rank,
              employeeId: base.employeeId,
              displayName: base.displayName,
              total: base.total,
              approvedRowCount: 2,
              isActive: base.isActive,
            ),
          ],
          <RankedEmployeeRow>[
            RankedEmployeeRow(
              rank: base.rank,
              employeeId: base.employeeId,
              displayName: base.displayName,
              total: base.total,
              approvedRowCount: base.approvedRowCount,
              isActive: false,
            ),
          ],
        ];

        for (final secondary in mutations) {
          final outcome = reconcileDay(
            validated: validated,
            roster: roster,
            settings: RatingSettings(),
            primaryRows: primary,
            secondaryRowsOverride: secondary,
          );
          expect(outcome.report.dualPathMatched, isFalse);
          expect(outcome.report.allPassed, isFalse);
          expect(
            outcome.issues.any(
              (i) =>
                  i.id == 'reconciliationMismatch:dualPath' &&
                  i.code == ValidationIssueCode.reconciliationMismatch &&
                  i.severity == IssueSeverity.blocking,
            ),
            isTrue,
          );
        }
      },
    );

    test('detects every ranking invariant failure without short-circuiting', () {
      final twoEmpRoster = RosterSnapshot(
        employees: <Employee>[
          activeEmp('e1', 'Nigar Əliyeva'),
          activeEmp('e2', 'Elçin Hüseynov'),
        ],
      );
      final twoSaleValidated = ValidatedDay(
        effectiveDate: runDate,
        approvedSales: <ApprovedSale>[
          approvedSale(rowIndex: 1, employeeId: 'e1', minorUnits: 2000),
          approvedSale(rowIndex: 2, employeeId: 'e2', minorUnits: 1000),
        ],
        fileReportedTotal: null,
        rowAccounting: balancedAccounting(approvedCount: 2),
        userExcludedAmount: Money.zero,
      );

      RankedEmployeeRow row({
        required int rank,
        required String id,
        required String name,
        required int minorUnits,
        required int count,
        bool isActive = true,
      }) => RankedEmployeeRow(
        rank: rank,
        employeeId: id,
        displayName: name,
        total: Money.fromMinorUnits(minorUnits),
        approvedRowCount: count,
        isActive: isActive,
      );

      final invalidCases = <List<RankedEmployeeRow>>[
        // 1) first rank != 1
        <RankedEmployeeRow>[
          row(
            rank: 2,
            id: 'e1',
            name: 'Nigar Əliyeva',
            minorUnits: 2000,
            count: 1,
          ),
          row(
            rank: 2,
            id: 'e2',
            name: 'Elçin Hüseynov',
            minorUnits: 1000,
            count: 1,
          ),
        ],
        // 2) increasing total
        <RankedEmployeeRow>[
          row(
            rank: 1,
            id: 'e2',
            name: 'Elçin Hüseynov',
            minorUnits: 1000,
            count: 1,
          ),
          row(
            rank: 2,
            id: 'e1',
            name: 'Nigar Əliyeva',
            minorUnits: 2000,
            count: 1,
          ),
        ],
        // 3) unequal rank on equal total
        <RankedEmployeeRow>[
          row(
            rank: 1,
            id: 'e1',
            name: 'Nigar Əliyeva',
            minorUnits: 1500,
            count: 1,
          ),
          row(
            rank: 2,
            id: 'e2',
            name: 'Elçin Hüseynov',
            minorUnits: 1500,
            count: 1,
          ),
        ],
        // 4) wrong rank after tie / descending step
        <RankedEmployeeRow>[
          row(
            rank: 1,
            id: 'e1',
            name: 'Nigar Əliyeva',
            minorUnits: 2000,
            count: 1,
          ),
          row(
            rank: 3,
            id: 'e2',
            name: 'Elçin Hüseynov',
            minorUnits: 1000,
            count: 1,
          ),
        ],
        // 5) duplicate employeeId
        <RankedEmployeeRow>[
          row(
            rank: 1,
            id: 'e1',
            name: 'Nigar Əliyeva',
            minorUnits: 1500,
            count: 1,
          ),
          row(
            rank: 1,
            id: 'e1',
            name: 'Nigar Əliyeva',
            minorUnits: 1500,
            count: 1,
          ),
        ],
        // 6) missing active employee when allowZeroSaleActiveEmployees is true
        <RankedEmployeeRow>[
          row(
            rank: 1,
            id: 'e1',
            name: 'Nigar Əliyeva',
            minorUnits: 3000,
            count: 2,
          ),
        ],
        // 7) inactive employee with 0 approved rows
        <RankedEmployeeRow>[
          row(
            rank: 1,
            id: 'e1',
            name: 'Nigar Əliyeva',
            minorUnits: 2000,
            count: 1,
          ),
          row(
            rank: 2,
            id: 'e2',
            name: 'Elçin Hüseynov',
            minorUnits: 1000,
            count: 1,
          ),
          row(
            rank: 3,
            id: 'e3',
            name: 'Ramin Əhmədov',
            minorUnits: 0,
            count: 0,
            isActive: false,
          ),
        ],
      ];

      for (final badPrimary in invalidCases) {
        final outcome = reconcileDay(
          validated: twoSaleValidated,
          roster: twoEmpRoster,
          settings: RatingSettings(),
          primaryRows: badPrimary,
          secondaryRowsOverride: badPrimary,
        );
        expect(outcome.report.invariantsPassed, isFalse);
        expect(outcome.report.allPassed, isFalse);
        expect(
          outcome.issues.any(
            (i) => i.id == 'reconciliationMismatch:invariants',
          ),
          isTrue,
        );
      }

      // 8) active zero-sale employee present when allowZeroSaleActiveEmployees is false
      final outcomeZeroActiveDisallowed = reconcileDay(
        validated: twoSaleValidated,
        roster: twoEmpRoster,
        settings: RatingSettings(allowZeroSaleActiveEmployees: false),
        primaryRows: <RankedEmployeeRow>[
          row(
            rank: 1,
            id: 'e1',
            name: 'Nigar Əliyeva',
            minorUnits: 2000,
            count: 1,
          ),
          row(
            rank: 2,
            id: 'e2',
            name: 'Elçin Hüseynov',
            minorUnits: 1000,
            count: 1,
          ),
          row(
            rank: 3,
            id: 'e3',
            name: 'Aysel Məmmədova',
            minorUnits: 0,
            count: 0,
          ),
        ],
      );
      expect(outcomeZeroActiveDisallowed.report.invariantsPassed, isFalse);

      // 9) active employee with approved sales missing when allowZeroSaleActiveEmployees is false,
      //    while inactive employee with sales is present.
      final mixedRoster = RosterSnapshot(
        employees: <Employee>[
          activeEmp('e1', 'Nigar Əliyeva'),
          activeEmp('e2', 'Elçin Hüseynov'),
          inactiveEmp('e3', 'Ramin Əhmədov'),
        ],
      );
      final mixedValidated = ValidatedDay(
        effectiveDate: runDate,
        approvedSales: <ApprovedSale>[
          approvedSale(rowIndex: 1, employeeId: 'e3', minorUnits: 2000),
          approvedSale(rowIndex: 2, employeeId: 'e1', minorUnits: 1000),
          approvedSale(rowIndex: 3, employeeId: 'e2', minorUnits: 500),
        ],
        fileReportedTotal: null,
        rowAccounting: balancedAccounting(approvedCount: 3),
        userExcludedAmount: Money.zero,
      );
      final missingActiveSaleOutcome = reconcileDay(
        validated: mixedValidated,
        roster: mixedRoster,
        settings: RatingSettings(allowZeroSaleActiveEmployees: false),
        primaryRows: <RankedEmployeeRow>[
          row(
            rank: 1,
            id: 'e3',
            name: 'Ramin Əhmədov',
            minorUnits: 2000,
            count: 1,
            isActive: false,
          ),
          row(
            rank: 2,
            id: 'e1',
            name: 'Nigar Əliyeva',
            minorUnits: 1500,
            count: 1,
          ),
        ],
      );
      expect(missingActiveSaleOutcome.report.invariantsPassed, isFalse);

      // Valid allowZeroSaleActiveEmployees: false with inactive + active employees passes.
      final validWithoutZero = computeGroupedRanking(
        mixedValidated,
        mixedRoster,
        RatingSettings(allowZeroSaleActiveEmployees: false),
      );
      final validOutcome = reconcileDay(
        validated: mixedValidated,
        roster: mixedRoster,
        settings: RatingSettings(allowZeroSaleActiveEmployees: false),
        primaryRows: validWithoutZero,
      );
      expect(validOutcome.report.allPassed, isTrue);
    });

    test('collects all failing check issues without short-circuiting', () {
      final roster = RosterSnapshot(
        employees: <Employee>[
          activeEmp('e1', 'Nigar Əliyeva'),
          activeEmp('e2', 'Elçin Hüseynov'),
        ],
      );
      final validated = ValidatedDay(
        effectiveDate: runDate,
        approvedSales: <ApprovedSale>[
          approvedSale(rowIndex: 1, employeeId: 'e1', minorUnits: 1000),
        ],
        fileReportedTotal: Money.fromMinorUnits(9999),
        rowAccounting: const RowAccounting(
          rowsRead: 99,
          approvedCount: 1,
          excludedStatusCount: 0,
          excludedDateCount: 0,
          blankCount: 0,
          rejectedCount: 0,
          userExcludedCount: 0,
          totalRowCount: 0,
        ),
        userExcludedAmount: Money.zero,
      );
      final badPrimary = <RankedEmployeeRow>[
        RankedEmployeeRow(
          rank: 2,
          employeeId: 'e1',
          displayName: 'Nigar Əliyeva',
          total: Money.fromMinorUnits(500),
          approvedRowCount: 1,
          isActive: true,
        ),
      ];

      final outcome = reconcileDay(
        validated: validated,
        roster: roster,
        settings: RatingSettings(),
        primaryRows: badPrimary,
      );

      expect(outcome.report.allPassed, isFalse);
      expect(outcome.issues.map((i) => i.id).toSet(), <String>{
        'reconciliationMismatch:rowAccounting',
        'reconciliationMismatch:moneyAccounting',
        'totalRowMismatch:reconcile',
        'reconciliationMismatch:dualPath',
        'reconciliationMismatch:invariants',
      });
    });
  });
}
