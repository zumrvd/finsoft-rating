import 'package:rating_core/rating_core.dart';
import 'package:test/test.dart';

import 'fixtures/mock_blueprint_dataset.dart';

void main() {
  void expectBlueprintResolvedOutcome(RankingResult result) {
    expect(result.runDate, mockBlueprintRunDate);
    expect(result.canExport, isTrue);
    expect(result.reconciliation, isNotNull);
    expect(result.reconciliation!.allPassed, isTrue);
    expect(result.reconciliation!.dualPathMatched, isTrue);
    expect(result.reconciliation!.invariantsPassed, isTrue);

    final blockingOrUnconfirmed = result.issues.where(
      (issue) =>
          issue.severity == IssueSeverity.blocking ||
          (issue.severity == IssueSeverity.needsConfirmation &&
              !issue.isResolved),
    );
    expect(blockingOrUnconfirmed, isEmpty);

    final rowAccounting = result.reconciliation!.rowAccounting;
    expect(rowAccounting.isBalanced, isTrue);
    expect(rowAccounting.rowsRead, 9);
    expect(rowAccounting.approvedCount, 7);
    expect(rowAccounting.excludedStatusCount, 1);
    expect(rowAccounting.excludedDateCount, 1);
    expect(rowAccounting.blankCount, 0);
    expect(rowAccounting.rejectedCount, 0);
    expect(rowAccounting.userExcludedCount, 0);
    expect(rowAccounting.totalRowCount, 0);
    expect(result.statusExclusionCounts, <String, int>{'cancelled': 1});

    final moneyAccounting = result.reconciliation!.moneyAccounting;
    expect(moneyAccounting.isBalanced, isTrue);
    expect(moneyAccounting.approvedInputSum, Money.fromMinorUnits(887050));
    expect(moneyAccounting.rankingTotalSum, Money.fromMinorUnits(887050));
    expect(moneyAccounting.rankingTotalSum.toCanonicalString(), '8870.50');
    expect(moneyAccounting.userExcludedSum, Money.zero);

    expect(result.rankedRows, hasLength(12));

    final expected =
        <
          ({
            int rank,
            String id,
            String name,
            int minorUnits,
            int approvedRowCount,
          })
        >[
          (
            rank: 1,
            id: 'emp-01',
            name: 'Nigar Əliyeva',
            minorUnits: 342050,
            approvedRowCount: 2,
          ),
          (
            rank: 2,
            id: 'emp-02',
            name: 'Elçin Hüseynov',
            minorUnits: 210000,
            approvedRowCount: 2,
          ),
          (
            rank: 2,
            id: 'emp-03',
            name: 'Günel Qasımova',
            minorUnits: 210000,
            approvedRowCount: 1,
          ),
          (
            rank: 4,
            id: 'emp-04',
            name: 'İlkin Rzayev',
            minorUnits: 95000,
            approvedRowCount: 1,
          ),
          (
            rank: 5,
            id: 'emp-05',
            name: 'Aysel Məmmədova',
            minorUnits: 30000,
            approvedRowCount: 1,
          ),
          (
            rank: 6,
            id: 'emp-07',
            name: 'Çinarə Babayeva',
            minorUnits: 0,
            approvedRowCount: 0,
          ),
          (
            rank: 6,
            id: 'emp-11',
            name: 'Leyla Isgəndərova',
            minorUnits: 0,
            approvedRowCount: 0,
          ),
          (
            rank: 6,
            id: 'emp-12',
            name: 'Orxan Həsənli',
            minorUnits: 0,
            approvedRowCount: 0,
          ),
          (
            rank: 6,
            id: 'emp-08',
            name: 'Ramin Əhmədov',
            minorUnits: 0,
            approvedRowCount: 0,
          ),
          (
            rank: 6,
            id: 'emp-09',
            name: 'Şəfa Nəbiyeva',
            minorUnits: 0,
            approvedRowCount: 0,
          ),
          (
            rank: 6,
            id: 'emp-06',
            name: 'Tural Quliyev',
            minorUnits: 0,
            approvedRowCount: 0,
          ),
          (
            rank: 6,
            id: 'emp-10',
            name: 'Ülvi Cəfərov',
            minorUnits: 0,
            approvedRowCount: 0,
          ),
        ];

    for (var i = 0; i < expected.length; i++) {
      final row = result.rankedRows[i];
      final exp = expected[i];
      expect(row.rank, exp.rank, reason: 'rank mismatch at index $i');
      expect(row.employeeId, exp.id, reason: 'id mismatch at index $i');
      expect(
        row.displayName,
        exp.name,
        reason: 'displayName mismatch at index $i',
      );
      expect(
        row.total,
        Money.fromMinorUnits(exp.minorUnits),
        reason: 'total mismatch at index $i',
      );
      expect(
        row.approvedRowCount,
        exp.approvedRowCount,
        reason: 'approvedRowCount mismatch at index $i',
      );
      expect(row.isActive, isTrue);
    }

    // Explicitly verify Günel uses roster casing rather than raw input casing.
    expect(result.rankedRows[2].displayName, isNot('GÜNEL QASIMOVA'));

    // Explicitly verify the 7 zero-sale employees share rank 6 in Ç, L, O, R, Ş, T, Ü order.
    final zeroSaleNames = result.rankedRows
        .where((row) => row.total.isZero)
        .map((row) => row.displayName)
        .toList();
    expect(zeroSaleNames, <String>[
      'Çinarə Babayeva',
      'Leyla Isgəndərova',
      'Orxan Həsənli',
      'Ramin Əhmədov',
      'Şəfa Nəbiyeva',
      'Tural Quliyev',
      'Ülvi Cəfərov',
    ]);
  }

  group('Blueprint Section 11 known-answer dataset', () {
    test(
      'blocks with multipleDatesPresent when selectedDate is null and lists 2026-12-01 and 2026-12-02',
      () {
        final result = buildRanking(
          buildMockBlueprintDay(selectedDate: null),
          buildMockBlueprintRoster(),
          RatingSettings(excludedStatuses: mockBlueprintExcludedStatuses),
        );

        expect(result.canExport, isFalse);
        expect(result.runDate, isNull);
        expect(result.reconciliation, isNull);
        expect(result.rankedRows, isEmpty);

        final multiDate = result.issues.where(
          (issue) => issue.code == ValidationIssueCode.multipleDatesPresent,
        );
        expect(multiDate, hasLength(1));
        final issue = multiDate.single;
        expect(issue.severity, IssueSeverity.blocking);
        expect(issue.params['count'], '2');
        expect(issue.params['dates'], contains('2026-12-01'));
        expect(issue.params['dates'], contains('2026-12-02'));
      },
    );

    test(
      'blocks with unresolvedEmployee for row 8 ("Aysel M.", 300.00) when selectedDate is 2026-12-02',
      () {
        final result = buildRanking(
          buildMockBlueprintDay(selectedDate: mockBlueprintRunDate),
          buildMockBlueprintRoster(),
          RatingSettings(excludedStatuses: mockBlueprintExcludedStatuses),
        );

        expect(result.canExport, isFalse);
        expect(result.runDate, mockBlueprintRunDate);
        expect(result.reconciliation, isNull);
        expect(result.rankedRows, isEmpty);

        final unresolved = result.issues
            .where(
              (issue) => issue.code == ValidationIssueCode.unresolvedEmployee,
            )
            .toList();
        expect(unresolved, hasLength(1));

        final issue = unresolved.single;
        expect(issue.id, mockAyselUnresolvedIssueId);
        expect(issue.severity, IssueSeverity.blocking);
        expect(issue.rowIndex, 8);
        expect(
          issue.location,
          CellLocation(sheet: mockBlueprintSheetName, row: 8),
        );
        expect(issue.params['row'], '8');
        expect(issue.params['amount'], '300.00');
        expect(issue.params['normalizedName'], mockAyselShortName);
      },
    );

    test(
      'produces exact blueprint ranking and reconciliation when "Aysel M." is resolved via EmployeeAlias',
      () {
        final roster = buildMockBlueprintRoster(
          aliases: <EmployeeAlias>[
            EmployeeAlias(
              id: 'alias-aysel-m',
              employeeId: mockAyselEmployeeId,
              aliasName: mockAyselShortName,
            ),
          ],
        );

        final result = buildRanking(
          buildMockBlueprintDay(selectedDate: mockBlueprintRunDate),
          roster,
          RatingSettings(excludedStatuses: mockBlueprintExcludedStatuses),
        );

        expectBlueprintResolvedOutcome(result);
      },
    );

    test(
      'produces exact blueprint ranking and reconciliation when "Aysel M." is resolved via IssueResolution.mappedEmployeeId',
      () {
        final settings = RatingSettings(
          excludedStatuses: mockBlueprintExcludedStatuses,
          resolutions: <String, IssueResolution>{
            mockAyselUnresolvedIssueId: IssueResolution(
              issueId: mockAyselUnresolvedIssueId,
              confirmed: true,
              reason: 'Matched short name to Aysel Məmmədova',
              mappedEmployeeId: mockAyselEmployeeId,
              saveAlias: true,
            ),
          },
        );

        final result = buildRanking(
          buildMockBlueprintDay(selectedDate: mockBlueprintRunDate),
          buildMockBlueprintRoster(),
          settings,
        );

        expectBlueprintResolvedOutcome(result);
      },
    );

    test(
      'balances reconciliation and excludes 300.00 when row 8 ("Aysel M.") is excluded by user',
      () {
        final settings = RatingSettings(
          excludedStatuses: mockBlueprintExcludedStatuses,
          resolutions: <String, IssueResolution>{
            mockAyselUnresolvedIssueId: IssueResolution(
              issueId: mockAyselUnresolvedIssueId,
              confirmed: true,
              reason: 'Row belongs to external contractor',
              excludeRow: true,
            ),
          },
        );

        final result = buildRanking(
          buildMockBlueprintDay(selectedDate: mockBlueprintRunDate),
          buildMockBlueprintRoster(),
          settings,
        );

        expect(result.canExport, isTrue);
        expect(result.reconciliation, isNotNull);
        expect(result.reconciliation!.allPassed, isTrue);

        final rowAccounting = result.reconciliation!.rowAccounting;
        expect(rowAccounting.isBalanced, isTrue);
        expect(rowAccounting.rowsRead, 9);
        expect(rowAccounting.approvedCount, 6);
        expect(rowAccounting.excludedStatusCount, 1);
        expect(rowAccounting.excludedDateCount, 1);
        expect(rowAccounting.blankCount, 0);
        expect(rowAccounting.rejectedCount, 0);
        expect(rowAccounting.userExcludedCount, 1);

        final moneyAccounting = result.reconciliation!.moneyAccounting;
        expect(moneyAccounting.isBalanced, isTrue);
        expect(moneyAccounting.approvedInputSum, Money.fromMinorUnits(887050));
        expect(moneyAccounting.rankingTotalSum, Money.fromMinorUnits(857050));
        expect(moneyAccounting.rankingTotalSum.toCanonicalString(), '8570.50');
        expect(moneyAccounting.userExcludedSum, Money.fromMinorUnits(30000));
        expect(moneyAccounting.userExcludedSum.toCanonicalString(), '300.00');

        // Aysel Məmmədova now has 0 sales and joins the rank-5 zero-sale tie.
        final ayselRow = result.rankedRows.singleWhere(
          (row) => row.employeeId == mockAyselEmployeeId,
        );
        expect(ayselRow.total, Money.zero);
        expect(ayselRow.approvedRowCount, 0);
        expect(ayselRow.rank, 5);
      },
    );

    test(
      'passes when a total row matches 8870.50 and blocks with totalRowMismatch when changed to 8870.51',
      () {
        final roster = buildMockBlueprintRoster(
          aliases: <EmployeeAlias>[
            EmployeeAlias(
              id: 'alias-aysel-m',
              employeeId: mockAyselEmployeeId,
              aliasName: mockAyselShortName,
            ),
          ],
        );

        final matchingResult = buildRanking(
          buildMockBlueprintDay(
            selectedDate: mockBlueprintRunDate,
            extraRows: <RawSaleRow>[buildMockBlueprintTotalRow('8870.50')],
          ),
          roster,
          RatingSettings(excludedStatuses: mockBlueprintExcludedStatuses),
        );

        expect(matchingResult.canExport, isTrue);
        expect(matchingResult.reconciliation, isNotNull);
        expect(matchingResult.reconciliation!.allPassed, isTrue);
        expect(matchingResult.reconciliation!.fileTotalMatched, isTrue);
        expect(matchingResult.reconciliation!.rowAccounting.rowsRead, 10);
        expect(matchingResult.reconciliation!.rowAccounting.totalRowCount, 1);
        expect(
          matchingResult.reconciliation!.moneyAccounting.fileReportedTotal,
          Money.fromMinorUnits(887050),
        );

        final mismatchResult = buildRanking(
          buildMockBlueprintDay(
            selectedDate: mockBlueprintRunDate,
            extraRows: <RawSaleRow>[buildMockBlueprintTotalRow('8870.51')],
          ),
          roster,
          RatingSettings(excludedStatuses: mockBlueprintExcludedStatuses),
        );

        expect(mismatchResult.canExport, isFalse);
        expect(mismatchResult.reconciliation, isNotNull);
        expect(mismatchResult.reconciliation!.allPassed, isFalse);
        expect(mismatchResult.reconciliation!.fileTotalMatched, isFalse);

        final mismatchIssues = mismatchResult.issues
            .where(
              (issue) => issue.code == ValidationIssueCode.totalRowMismatch,
            )
            .toList();
        expect(mismatchIssues, hasLength(1));
        expect(mismatchIssues.single.severity, IssueSeverity.blocking);
        expect(mismatchIssues.single.params['fileReportedTotal'], '8870.51');
        expect(mismatchIssues.single.params['approvedInputSum'], '8870.50');
      },
    );
  });
}
