import 'package:glados/glados.dart';
import 'package:rating_core/rating_core.dart';

final LocalDate _runDate = LocalDate(2026, 12, 2);
final LocalDate _otherDate = LocalDate(2026, 12, 1);

const List<({String name, String alias})> _employeePool =
    <({String name, String alias})>[
      (name: 'Nigar Əliyeva', alias: 'N. Əliyeva'),
      (name: 'Elçin Hüseynov', alias: 'E. Hüseynov'),
      (name: 'Günel Qasımova', alias: 'G. Qasımova'),
      (name: 'İlkin Rzayev', alias: 'İ. Rzayev'),
      (name: 'Aysel Məmmədova', alias: 'Aysel M.'),
      (name: 'Tural Quliyev', alias: 'T. Quliyev'),
      (name: 'Çinarə Babayeva', alias: 'Ç. Babayeva'),
      (name: 'Ramin Əhmədov', alias: 'R. Əhmədov'),
      (name: 'Şəfa Nəbiyeva', alias: 'Ş. Nəbiyeva'),
      (name: 'Ülvi Cəfərov', alias: 'Ü. Cəfərov'),
      (name: 'Leyla İsgəndərova', alias: 'L. İsgəndərova'),
      (name: 'Orxan Həsənli', alias: 'O. Həsənli'),
      (name: 'Fərid Kərimov', alias: 'F. Kərimov'),
      (name: 'Səbinə Vəliyeva', alias: 'S. Vəliyeva'),
      (name: 'Murad Abbasov', alias: 'M. Abbasov'),
      (name: 'Zəhra Orucova', alias: 'Z. Orucova'),
      (name: 'Bəhruz Sadiqov', alias: 'B. Sadiqov'),
      (name: 'Dilarə Xəlilova', alias: 'D. Xəlilova'),
      (name: 'Həsən İbrahimov', alias: 'H. İbrahimov'),
      (name: 'Xədicə Tağıyeva', alias: 'X. Tağıyeva'),
    ];

final class _RowSpec {
  const _RowSpec({
    required this.employeeIndex,
    required this.useAlias,
    required this.useOtherDate,
    required this.isBlank,
    required this.status,
    required this.minorUnits,
  });

  final int employeeIndex;
  final bool useAlias;
  final bool useOtherDate;
  final bool isBlank;
  final String status;
  final int minorUnits;
}

final class _Scenario {
  const _Scenario({
    required this.roster,
    required this.rows,
    required this.allowZeroSaleActiveEmployees,
    required this.flagZeroAmounts,
    required this.shuffleSeed,
    required this.splitParts,
    required this.zeroTargetIndex,
  });

  final RosterSnapshot roster;
  final List<RawSaleRow> rows;
  final bool allowZeroSaleActiveEmployees;
  final bool flagZeroAmounts;
  final int shuffleSeed;
  final int splitParts;
  final int zeroTargetIndex;
}

Generator<_RowSpec> _rowSpecGenerator() {
  return any.combine5(
    any.intInRange(0, _employeePool.length),
    any.bool,
    any.intInRange(0, 10),
    any.choose(<String>['Approved', 'Confirmed', 'Cancelled', 'Pending']),
    any.choose(<int>[0, 1, 25, 100, 25050, 50000, 125075, 250000]),
    (
      int empIndex,
      bool useAlias,
      int dateOrBlankBucket,
      String status,
      int minorUnits,
    ) => _RowSpec(
      employeeIndex: empIndex,
      useAlias: useAlias,
      useOtherDate: dateOrBlankBucket == 8,
      isBlank: dateOrBlankBucket == 9,
      status: status,
      minorUnits: minorUnits,
    ),
  );
}

Generator<_Scenario> _scenarioGenerator({
  bool requirePositiveApprovedRow = false,
  bool forceFlagZeroFalse = false,
}) {
  return any.combine5(
    any.intInRange(1, _employeePool.length + 1),
    any.listWithLengthInRange(
      requirePositiveApprovedRow ? 1 : 0,
      101,
      _rowSpecGenerator(),
    ),
    any.listWithLength(_employeePool.length, any.bool),
    any.intInRange(1, 100000),
    any.intInRange(0, 8),
    (
      int rosterSize,
      List<_RowSpec> rowSpecs,
      List<bool> activeFlags,
      int seed,
      int modeBits,
    ) {
      final employees = <Employee>[];
      final aliases = <EmployeeAlias>[];
      var hasActive = false;

      for (var i = 0; i < rosterSize; i++) {
        final spec = _employeePool[i];
        final isActive = i == 0 && !hasActive ? true : activeFlags[i];
        if (isActive) {
          hasActive = true;
        }
        final id = 'emp-${(i + 1).toString().padLeft(2, '0')}';
        employees.add(
          Employee(
            id: id,
            fullName: spec.name,
            externalId: 'EXT-$id',
            isActive: isActive,
          ),
        );
        aliases.add(
          EmployeeAlias(
            id: 'alias-${(i + 1).toString().padLeft(2, '0')}',
            employeeId: id,
            aliasName: spec.alias,
          ),
        );
      }

      final rows = <RawSaleRow>[];
      for (var i = 0; i < rowSpecs.length; i++) {
        final spec = rowSpecs[i];
        final rowIndex = i + 1;
        final location = CellLocation(sheet: 'Satis', row: rowIndex);
        if (spec.isBlank && !(requirePositiveApprovedRow && i == 0)) {
          rows.add(
            RawSaleRow(
              rowIndex: rowIndex,
              location: location,
              kind: RowKind.blank,
            ),
          );
          continue;
        }
        final empIdx = spec.employeeIndex % rosterSize;
        final empSpec = _employeePool[empIdx];
        final usePositiveApproved = requirePositiveApprovedRow && i == 0;
        final date = usePositiveApproved
            ? _runDate
            : (spec.useOtherDate ? _otherDate : _runDate);
        final status = usePositiveApproved ? 'Approved' : spec.status;
        final amountUnits = usePositiveApproved && spec.minorUnits < 2
            ? 1500
            : spec.minorUnits;

        rows.add(
          RawSaleRow(
            rowIndex: rowIndex,
            location: location,
            kind: RowKind.data,
            date: date,
            employeeName: spec.useAlias ? empSpec.alias : empSpec.name,
            saleId: 'SALE-$rowIndex',
            status: status,
            amount: Money.fromMinorUnits(amountUnits),
          ),
        );
      }

      final allowZeroActive = (modeBits & 1) == 0;
      final flagZero = forceFlagZeroFalse ? false : ((modeBits & 2) == 0);
      final splitParts = 2 + (seed % 4);
      final zeroTargetIndex = seed % rosterSize;

      return _Scenario(
        roster: RosterSnapshot(employees: employees, aliases: aliases),
        rows: rows,
        allowZeroSaleActiveEmployees: allowZeroActive,
        flagZeroAmounts: flagZero,
        shuffleSeed: seed,
        splitParts: splitParts,
        zeroTargetIndex: zeroTargetIndex,
      );
    },
  );
}

RatingSettings _settingsWithConfirmations(
  DayInput day,
  RosterSnapshot roster, {
  required bool allowZeroSaleActiveEmployees,
  required bool flagZeroAmounts,
}) {
  final baseSettings = RatingSettings(
    approvedStatuses: const <String>{'approved', 'confirmed', 'zerocheck'},
    excludedStatuses: const <String>{'cancelled', 'pending'},
    allowZeroSaleActiveEmployees: allowZeroSaleActiveEmployees,
    flagZeroAmounts: flagZeroAmounts,
  );
  final validated = validateDay(day, roster, baseSettings);
  final resolutions = <String, IssueResolution>{};
  for (final issue in validated.issues) {
    if (issue.severity == IssueSeverity.needsConfirmation) {
      resolutions[issue.id] = IssueResolution(
        issueId: issue.id,
        confirmed: true,
        reason: 'Avtomatik test təsdiqi',
      );
    }
  }
  return RatingSettings(
    approvedStatuses: baseSettings.approvedStatuses,
    excludedStatuses: baseSettings.excludedStatuses,
    allowZeroSaleActiveEmployees: allowZeroSaleActiveEmployees,
    flagZeroAmounts: flagZeroAmounts,
    resolutions: resolutions,
  );
}

List<RawSaleRow> _reindexRows(List<RawSaleRow> rows) {
  final reindexed = <RawSaleRow>[];
  for (var i = 0; i < rows.length; i++) {
    final source = rows[i];
    final rowIndex = i + 1;
    reindexed.add(
      RawSaleRow(
        rowIndex: rowIndex,
        location: CellLocation(sheet: source.location.sheet, row: rowIndex),
        kind: source.kind,
        date: source.date,
        rawDateText: source.rawDateText,
        employeeName: source.employeeName,
        employeeExternalId: source.employeeExternalId,
        saleId: source.saleId,
        status: source.status,
        amount: source.amount,
        rawAmountText: source.rawAmountText,
        parseFailureCode: source.parseFailureCode,
        hasUncachedFormula: source.hasUncachedFormula,
      ),
    );
  }
  return reindexed;
}

void _expectSameRankedRowsOrderAndTotals(
  List<RankedEmployeeRow> actual,
  List<RankedEmployeeRow> expected, {
  String? allowCountIncreaseEmployeeId,
  int expectedCountDelta = 0,
}) {
  expect(actual.length, equals(expected.length));
  for (var i = 0; i < actual.length; i++) {
    final a = actual[i];
    final e = expected[i];
    expect(a.rank, equals(e.rank));
    expect(a.employeeId, equals(e.employeeId));
    expect(a.displayName, equals(e.displayName));
    expect(a.total, equals(e.total));
    expect(a.isActive, equals(e.isActive));
    if (a.employeeId == allowCountIncreaseEmployeeId) {
      expect(
        a.approvedRowCount,
        equals(e.approvedRowCount + expectedCountDelta),
      );
    } else {
      expect(a.approvedRowCount, equals(e.approvedRowCount));
    }
  }
}

void main() {
  group('Ranking & reconciliation property-based tests', () {
    Glados(
      _scenarioGenerator(),
      ExploreConfig(initialSize: 10, numRuns: 200, random: Random(3001)),
    ).test(
      'sum conservation, row accounting, dual path, and ranking invariants hold',
      (scenario) {
        final day = DayInput(selectedDate: _runDate, rows: scenario.rows);
        final settings = _settingsWithConfirmations(
          day,
          scenario.roster,
          allowZeroSaleActiveEmployees: scenario.allowZeroSaleActiveEmployees,
          flagZeroAmounts: scenario.flagZeroAmounts,
        );
        final result = buildRanking(day, scenario.roster, settings);

        expect(result.canExport, isTrue);
        final report = result.reconciliation!;
        expect(report.allPassed, isTrue);
        expect(report.rowAccounting.isBalanced, isTrue);
        expect(report.moneyAccounting.isBalanced, isTrue);
        expect(report.dualPathMatched, isTrue);
        expect(report.invariantsPassed, isTrue);

        final rankedSum = Money.sum(result.rankedRows.map((row) => row.total));
        expect(rankedSum, equals(report.moneyAccounting.approvedInputSum));
        expect(rankedSum, equals(report.moneyAccounting.rankingTotalSum));

        final rows = result.rankedRows;
        if (rows.isNotEmpty) {
          expect(rows.first.rank, equals(1));
          for (var i = 1; i < rows.length; i++) {
            expect(rows[i].rank >= rows[i - 1].rank, isTrue);
            expect(rows[i].total <= rows[i - 1].total, isTrue);
            if (rows[i].total == rows[i - 1].total) {
              expect(rows[i].rank, equals(rows[i - 1].rank));
            } else {
              expect(rows[i].rank, equals(i + 1));
            }
          }
        }

        // Inactive employees with zero sales never appear.
        for (final row in rows) {
          if (!row.isActive) {
            expect(row.approvedRowCount > 0, isTrue);
          }
        }

        // Zero-sale active employees all sit at the bottom sharing last rank.
        if (scenario.allowZeroSaleActiveEmployees) {
          final zeroSaleRows = rows
              .where((row) => row.approvedRowCount == 0)
              .toList();
          final expectedActiveZeroCount = scenario.roster.employees.where((e) {
            if (!e.isActive) {
              return false;
            }
            return !rows.any(
              (r) => r.employeeId == e.id && r.approvedRowCount > 0,
            );
          }).length;
          expect(zeroSaleRows.length, equals(expectedActiveZeroCount));
          if (zeroSaleRows.isNotEmpty) {
            final lastRank = rows.last.rank;
            for (final zeroRow in zeroSaleRows) {
              expect(zeroRow.total, equals(Money.zero));
              expect(zeroRow.rank, equals(lastRank));
              expect(zeroRow.isActive, isTrue);
            }
            final zeroTotalStart = rows.indexWhere(
              (row) => row.total == Money.zero,
            );
            expect(zeroTotalStart, isNot(equals(-1)));
            for (var i = zeroTotalStart; i < rows.length; i++) {
              expect(rows[i].total, equals(Money.zero));
              expect(rows[i].rank, equals(lastRank));
              if (i > zeroTotalStart) {
                expect(
                  AzerbaijaniCollation.compare(
                        rows[i - 1].displayName,
                        rows[i].displayName,
                      ) <=
                      0,
                  isTrue,
                );
              }
            }
          }
        }
      },
    );

    Glados(
      _scenarioGenerator(),
      ExploreConfig(initialSize: 10, numRuns: 150, random: Random(3002)),
    ).test('permutation invariance: shuffling input rows preserves ranking', (
      scenario,
    ) {
      final dayA = DayInput(selectedDate: _runDate, rows: scenario.rows);
      final settingsA = _settingsWithConfirmations(
        dayA,
        scenario.roster,
        allowZeroSaleActiveEmployees: scenario.allowZeroSaleActiveEmployees,
        flagZeroAmounts: scenario.flagZeroAmounts,
      );
      final resultA = buildRanking(dayA, scenario.roster, settingsA);

      final shuffledList = scenario.rows.toList()
        ..shuffle(Random(scenario.shuffleSeed));
      final dayB = DayInput(
        selectedDate: _runDate,
        rows: _reindexRows(shuffledList),
      );
      final settingsB = _settingsWithConfirmations(
        dayB,
        scenario.roster,
        allowZeroSaleActiveEmployees: scenario.allowZeroSaleActiveEmployees,
        flagZeroAmounts: scenario.flagZeroAmounts,
      );
      final resultB = buildRanking(dayB, scenario.roster, settingsB);

      expect(resultA.canExport, isTrue);
      expect(resultB.canExport, isTrue);
      _expectSameRankedRowsOrderAndTotals(
        resultB.rankedRows,
        resultA.rankedRows,
      );
      expect(
        resultB.reconciliation!.moneyAccounting.rankingTotalSum,
        equals(resultA.reconciliation!.moneyAccounting.rankingTotalSum),
      );
      expect(
        resultB.reconciliation!.moneyAccounting.approvedInputSum,
        equals(resultA.reconciliation!.moneyAccounting.approvedInputSum),
      );
    });

    Glados(
      _scenarioGenerator(requirePositiveApprovedRow: true),
      ExploreConfig(initialSize: 10, numRuns: 150, random: Random(3003)),
    ).test(
      'split invariance: splitting one approved sale preserves totals and ranks',
      (scenario) {
        final dayBefore = DayInput(selectedDate: _runDate, rows: scenario.rows);
        final settingsBefore = _settingsWithConfirmations(
          dayBefore,
          scenario.roster,
          allowZeroSaleActiveEmployees: scenario.allowZeroSaleActiveEmployees,
          flagZeroAmounts: scenario.flagZeroAmounts,
        );
        final validatedBefore = validateDay(
          dayBefore,
          scenario.roster,
          settingsBefore,
        );
        final resultBefore = buildRanking(
          dayBefore,
          scenario.roster,
          settingsBefore,
        );

        final targetSale = validatedBefore.approvedSales.firstWhere(
          (sale) => sale.amount.minorUnits >= 2,
        );
        final totalMinor = targetSale.amount.minorUnits;
        final partsCount = totalMinor < scenario.splitParts
            ? totalMinor
            : scenario.splitParts;
        final basePart = totalMinor ~/ partsCount;
        final remainder = totalMinor % partsCount;

        final sourceRow = scenario.rows[targetSale.rowIndex - 1];
        final expandedRows = <RawSaleRow>[];
        for (var i = 0; i < scenario.rows.length; i++) {
          if (i != targetSale.rowIndex - 1) {
            expandedRows.add(scenario.rows[i]);
            continue;
          }
          for (var p = 0; p < partsCount; p++) {
            final partUnits = basePart + (p == 0 ? remainder : 0);
            expandedRows.add(
              RawSaleRow(
                rowIndex: 1,
                location: sourceRow.location,
                kind: RowKind.data,
                date: sourceRow.date,
                employeeName: sourceRow.employeeName,
                employeeExternalId: sourceRow.employeeExternalId,
                saleId: '${sourceRow.saleId}-part-$p',
                status: sourceRow.status,
                amount: Money.fromMinorUnits(partUnits),
              ),
            );
          }
        }

        final dayAfter = DayInput(
          selectedDate: _runDate,
          rows: _reindexRows(expandedRows),
        );
        final settingsAfter = _settingsWithConfirmations(
          dayAfter,
          scenario.roster,
          allowZeroSaleActiveEmployees: scenario.allowZeroSaleActiveEmployees,
          flagZeroAmounts: scenario.flagZeroAmounts,
        );
        final resultAfter = buildRanking(
          dayAfter,
          scenario.roster,
          settingsAfter,
        );

        expect(resultBefore.canExport, isTrue);
        expect(resultAfter.canExport, isTrue);
        _expectSameRankedRowsOrderAndTotals(
          resultAfter.rankedRows,
          resultBefore.rankedRows,
          allowCountIncreaseEmployeeId: targetSale.employeeId,
          expectedCountDelta: partsCount - 1,
        );
        expect(
          resultAfter.reconciliation!.rowAccounting.rowsRead,
          equals(
            resultBefore.reconciliation!.rowAccounting.rowsRead +
                (partsCount - 1),
          ),
        );
        expect(
          resultAfter.reconciliation!.rowAccounting.approvedCount,
          equals(
            resultBefore.reconciliation!.rowAccounting.approvedCount +
                (partsCount - 1),
          ),
        );
      },
    );

    Glados(
      _scenarioGenerator(forceFlagZeroFalse: true),
      ExploreConfig(initialSize: 10, numRuns: 150, random: Random(3004)),
    ).test(
      'zero-amount invariance: adding zero approved row with flagZeroAmounts: false preserves ranks, totals, and canExport',
      (scenario) {
        final dayBefore = DayInput(selectedDate: _runDate, rows: scenario.rows);
        final settings = _settingsWithConfirmations(
          dayBefore,
          scenario.roster,
          allowZeroSaleActiveEmployees: scenario.allowZeroSaleActiveEmployees,
          flagZeroAmounts: false,
        );
        final resultBefore = buildRanking(dayBefore, scenario.roster, settings);
        if (resultBefore.issues.any(
          (i) => i.code == ValidationIssueCode.noRowsForSelectedDate,
        )) {
          // S14A F5: when every row is on another date the run can never
          // export, so the zero-amount invariance has no baseline to compare.
          expect(resultBefore.canExport, isFalse);
          return;
        }
        expect(resultBefore.canExport, isTrue);

        // Pick an active employee (always present because generator guarantees
        // employee 0 is active) so they appear in rankedRows under either toggle
        // only when they have a row or allowZeroSaleActiveEmployees is true.
        // When allowZeroSaleActiveEmployees is false, pick an employee already
        // in rankedRows if any, else skip adding to an absent zero-sale employee.
        final Employee targetEmployee;
        if (scenario.allowZeroSaleActiveEmployees) {
          final activeEmployees = scenario.roster.employees
              .where((e) => e.isActive)
              .toList();
          targetEmployee =
              activeEmployees[scenario.zeroTargetIndex %
                  activeEmployees.length];
        } else {
          final existingActiveRankedIds = resultBefore.rankedRows
              .where((r) => r.isActive)
              .map((r) => r.employeeId)
              .toSet();
          if (existingActiveRankedIds.isEmpty) {
            return;
          }
          targetEmployee = scenario.roster.employees.firstWhere(
            (e) => e.isActive && existingActiveRankedIds.contains(e.id),
          );
        }

        final nextRowIndex = scenario.rows.length + 1;
        final rowsWithZero = <RawSaleRow>[
          ...scenario.rows,
          RawSaleRow(
            rowIndex: nextRowIndex,
            location: CellLocation(sheet: 'Satis', row: nextRowIndex),
            kind: RowKind.data,
            date: _runDate,
            employeeName: targetEmployee.fullName,
            saleId: 'ZERO-$nextRowIndex',
            status: 'ZeroCheck',
            amount: Money.zero,
          ),
        ];

        final dayAfter = DayInput(selectedDate: _runDate, rows: rowsWithZero);
        final resultAfter = buildRanking(dayAfter, scenario.roster, settings);

        expect(resultAfter.canExport, isTrue);
        _expectSameRankedRowsOrderAndTotals(
          resultAfter.rankedRows,
          resultBefore.rankedRows,
          allowCountIncreaseEmployeeId: targetEmployee.id,
          expectedCountDelta: 1,
        );
      },
    );
  });
}
