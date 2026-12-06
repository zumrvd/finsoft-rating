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

  group('buildRanking', () {
    test(
      'sums positive and negative approved rows in exact minor units and passes reconciliation',
      () {
        final roster = RosterSnapshot(
          employees: <Employee>[
            activeEmp('e1', 'Nigar Əliyeva'),
            activeEmp('e2', 'Elçin Hüseynov'),
          ],
        );
        final settings = RatingSettings(
          excludedStatuses: const <String>{'cancelled'},
          resolutions: <String, IssueResolution>{
            'negativeAmount:row:2': IssueResolution(
              issueId: 'negativeAmount:row:2',
              confirmed: true,
              reason: 'Confirmed return adjustment',
            ),
          },
        );
        final day = DayInput(
          rows: <RawSaleRow>[
            dataRow(
              rowIndex: 1,
              employeeName: 'Nigar Əliyeva',
              amount: Money.fromMinorUnits(152050),
            ),
            dataRow(
              rowIndex: 2,
              employeeName: 'Nigar Əliyeva',
              amount: Money.fromMinorUnits(-22025),
            ),
            dataRow(
              rowIndex: 3,
              employeeName: 'Elçin Hüseynov',
              status: 'Cancelled',
              amount: Money.fromMinorUnits(40000),
            ),
          ],
        );

        final result = buildRanking(day, roster, settings);

        expect(result.runDate, runDate);
        expect(result.reconciliation, isNotNull);
        expect(result.reconciliation!.allPassed, isTrue);
        expect(result.canExport, isTrue);
        expect(result.statusExclusionCounts, <String, int>{'cancelled': 1});
        expect(result.rankedRows, hasLength(2));

        expect(result.rankedRows[0].rank, 1);
        expect(result.rankedRows[0].employeeId, 'e1');
        expect(result.rankedRows[0].displayName, 'Nigar Əliyeva');
        expect(result.rankedRows[0].total, Money.fromMinorUnits(130025));
        expect(result.rankedRows[0].approvedRowCount, 2);
        expect(result.rankedRows[0].isActive, isTrue);

        expect(result.rankedRows[1].rank, 2);
        expect(result.rankedRows[1].employeeId, 'e2');
        expect(result.rankedRows[1].total, Money.zero);
        expect(result.rankedRows[1].approvedRowCount, 0);
      },
    );

    test(
      'preserves canonical roster display spelling on case and alias matches',
      () {
        final roster = RosterSnapshot(
          employees: <Employee>[
            activeEmp('e1', 'Günel Qasımova'),
            activeEmp('e2', 'Aysel Məmmədova'),
            activeEmp('e3', 'İlkin Rzayev'),
          ],
          aliases: <EmployeeAlias>[
            EmployeeAlias(id: 'a1', employeeId: 'e2', aliasName: 'Aysel M.'),
          ],
        );
        final day = DayInput(
          rows: <RawSaleRow>[
            dataRow(
              rowIndex: 1,
              employeeName: 'GÜNEL QASIMOVA',
              amount: Money.fromMinorUnits(210000),
            ),
            dataRow(
              rowIndex: 2,
              employeeName: 'Aysel M.',
              amount: Money.fromMinorUnits(30000),
            ),
            dataRow(
              rowIndex: 3,
              employeeName: 'ILKIN RZAYEV',
              amount: Money.fromMinorUnits(95000),
            ),
          ],
        );

        final result = buildRanking(day, roster, RatingSettings());

        expect(
          result.rankedRows.map((row) => row.displayName).toList(),
          <String>['Günel Qasımova', 'İlkin Rzayev', 'Aysel Məmmədova'],
        );
      },
    );

    test(
      'assigns competition ranks 1, 2, 2, 4 and breaks ties with Azerbaijani collation',
      () {
        final roster = RosterSnapshot(
          employees: <Employee>[
            activeEmp('e1', 'Şəfa Nəbiyeva'),
            activeEmp('e2', 'Çinarə Babayeva'),
            activeEmp('e3', 'İlkin Rzayev'),
            activeEmp('e4', 'Ismayıl Əliyev'),
            activeEmp('e5', 'Ülvi Cəfərov'),
            activeEmp('e6', 'Ömər Quliyev'),
            activeEmp('e7', 'Əli Həsənov'),
          ],
        );
        final day = DayInput(
          rows: <RawSaleRow>[
            dataRow(
              rowIndex: 1,
              employeeName: 'Şəfa Nəbiyeva',
              amount: Money.fromMinorUnits(50000),
            ),
            dataRow(
              rowIndex: 2,
              employeeName: 'İlkin Rzayev',
              amount: Money.fromMinorUnits(30000),
            ),
            dataRow(
              rowIndex: 3,
              employeeName: 'Ismayıl Əliyev',
              amount: Money.fromMinorUnits(30000),
            ),
            dataRow(
              rowIndex: 4,
              employeeName: 'Çinarə Babayeva',
              amount: Money.fromMinorUnits(10000),
            ),
            dataRow(
              rowIndex: 5,
              employeeName: 'Ülvi Cəfərov',
              amount: Money.zero,
            ),
            dataRow(
              rowIndex: 6,
              employeeName: 'Ömər Quliyev',
              amount: Money.zero,
            ),
            dataRow(
              rowIndex: 7,
              employeeName: 'Əli Həsənov',
              amount: Money.zero,
            ),
          ],
        );
        final settings = RatingSettings(flagZeroAmounts: false);

        final result = buildRanking(day, roster, settings);

        expect(
          result.rankedRows
              .map((r) => (r.rank, r.displayName, r.total.minorUnits))
              .toList(),
          <(int, String, int)>[
            (1, 'Şəfa Nəbiyeva', 50000),
            (2, 'Ismayıl Əliyev', 30000),
            (2, 'İlkin Rzayev', 30000),
            (4, 'Çinarə Babayeva', 10000),
            (5, 'Əli Həsənov', 0),
            (5, 'Ömər Quliyev', 0),
            (5, 'Ülvi Cəfərov', 0),
          ],
        );
      },
    );

    test(
      'places 7 zero-sale active employees at bottom sharing rank 6 sorted in Azerbaijani, and omits them when disabled',
      () {
        final roster = RosterSnapshot(
          employees: <Employee>[
            activeEmp('e1', 'Nigar Əliyeva'),
            activeEmp('e2', 'Elçin Hüseynov'),
            activeEmp('e3', 'Günel Qasımova'),
            activeEmp('e4', 'İlkin Rzayev'),
            activeEmp('e5', 'Aysel Məmmədova'),
            activeEmp('e6', 'Tural Quliyev'),
            activeEmp('e7', 'Çinarə Babayeva'),
            activeEmp('e8', 'Ramin Əhmədov'),
            activeEmp('e9', 'Şəfa Nəbiyeva'),
            activeEmp('e10', 'Ülvi Cəfərov'),
            activeEmp('e11', 'Leyla Isgəndərova'),
            activeEmp('e12', 'Orxan Həsənli'),
          ],
        );
        final day = DayInput(
          rows: <RawSaleRow>[
            dataRow(
              rowIndex: 1,
              employeeName: 'Nigar Əliyeva',
              amount: Money.fromMinorUnits(342050),
            ),
            dataRow(
              rowIndex: 2,
              employeeName: 'Elçin Hüseynov',
              amount: Money.fromMinorUnits(210000),
            ),
            dataRow(
              rowIndex: 3,
              employeeName: 'Günel Qasımova',
              amount: Money.fromMinorUnits(210000),
            ),
            dataRow(
              rowIndex: 4,
              employeeName: 'İlkin Rzayev',
              amount: Money.fromMinorUnits(95000),
            ),
            dataRow(
              rowIndex: 5,
              employeeName: 'Aysel Məmmədova',
              amount: Money.fromMinorUnits(30000),
            ),
          ],
        );

        final withZeros = buildRanking(day, roster, RatingSettings());
        expect(withZeros.rankedRows, hasLength(12));
        expect(withZeros.rankedRows.take(5).map((r) => r.rank).toList(), <int>[
          1,
          2,
          2,
          4,
          5,
        ]);
        final zeroRows = withZeros.rankedRows.skip(5).toList();
        expect(zeroRows.every((r) => r.rank == 6), isTrue);
        expect(zeroRows.every((r) => r.total == Money.zero), isTrue);
        expect(zeroRows.every((r) => r.approvedRowCount == 0), isTrue);
        expect(zeroRows.map((r) => r.displayName).toList(), <String>[
          'Çinarə Babayeva',
          'Leyla Isgəndərova',
          'Orxan Həsənli',
          'Ramin Əhmədov',
          'Şəfa Nəbiyeva',
          'Tural Quliyev',
          'Ülvi Cəfərov',
        ]);

        final withoutZeros = buildRanking(
          day,
          roster,
          RatingSettings(allowZeroSaleActiveEmployees: false),
        );
        expect(withoutZeros.rankedRows, hasLength(5));
        expect(
          withoutZeros.rankedRows.every((r) => r.total > Money.zero),
          isTrue,
        );
      },
    );

    test(
      'assigns rank 1 to every active employee on a confirmed all-zero empty file',
      () {
        final roster = RosterSnapshot(
          employees: <Employee>[
            activeEmp('e1', 'Ülvi Cəfərov'),
            activeEmp('e2', 'Çinarə Babayeva'),
            activeEmp('e3', 'Əli Həsənov'),
          ],
        );
        final settings = RatingSettings(
          resolutions: <String, IssueResolution>{
            'emptyDataFile:global': IssueResolution(
              issueId: 'emptyDataFile:global',
              confirmed: true,
              reason: 'No sales recorded today',
            ),
          },
        );
        final day = DayInput(selectedDate: runDate, rows: const <RawSaleRow>[]);

        final result = buildRanking(day, roster, settings);

        expect(result.runDate, runDate);
        expect(result.rankedRows, hasLength(3));
        expect(result.rankedRows.every((r) => r.rank == 1), isTrue);
        expect(result.rankedRows.every((r) => r.total == Money.zero), isTrue);
        expect(result.rankedRows.map((r) => r.displayName).toList(), <String>[
          'Çinarə Babayeva',
          'Əli Həsənov',
          'Ülvi Cəfərov',
        ]);
      },
    );

    test(
      'returns empty unmodifiable rankedRows for empty roster and empty file',
      () {
        final settings = RatingSettings(
          resolutions: <String, IssueResolution>{
            'emptyDataFile:global': IssueResolution(
              issueId: 'emptyDataFile:global',
              confirmed: true,
              reason: 'Confirmed empty test',
            ),
          },
        );
        final day = DayInput(selectedDate: runDate, rows: const <RawSaleRow>[]);

        final result = buildRanking(day, RosterSnapshot(), settings);

        expect(result.rankedRows, isEmpty);
        expect(result.reconciliation, isNotNull);
        expect(result.reconciliation!.allPassed, isTrue);
        expect(result.canExport, isTrue);
        expect(
          () => result.rankedRows.add(
            RankedEmployeeRow(
              rank: 1,
              employeeId: 'e1',
              displayName: 'Test',
              total: Money.zero,
              approvedRowCount: 0,
              isActive: true,
            ),
          ),
          throwsUnsupportedError,
        );
      },
    );

    test(
      'excludes inactive employee with zero sales and includes inactive employee with approved sales',
      () {
        final roster = RosterSnapshot(
          employees: <Employee>[
            activeEmp('e1', 'Nigar Əliyeva'),
            inactiveEmp('e2', 'Ramin Əhmədov'),
            inactiveEmp('e3', 'Aysel Məmmədova'),
          ],
        );
        final day = DayInput(
          rows: <RawSaleRow>[
            dataRow(
              rowIndex: 1,
              employeeName: 'Nigar Əliyeva',
              amount: Money.fromMinorUnits(100000),
            ),
            dataRow(
              rowIndex: 2,
              employeeName: 'Ramin Əhmədov',
              amount: Money.fromMinorUnits(50000),
            ),
          ],
        );

        final result = buildRanking(day, roster, RatingSettings());

        expect(result.canExport, isFalse);
        expect(
          result.issues.any(
            (i) => i.code == ValidationIssueCode.inactiveEmployeeWithSales,
          ),
          isTrue,
        );
        expect(result.rankedRows, hasLength(2));
        expect(result.rankedRows[0].employeeId, 'e1');
        expect(result.rankedRows[0].isActive, isTrue);
        expect(result.rankedRows[1].employeeId, 'e2');
        expect(result.rankedRows[1].isActive, isFalse);
        expect(result.rankedRows[1].total, Money.fromMinorUnits(50000));
        expect(result.rankedRows.any((r) => r.employeeId == 'e3'), isFalse);
      },
    );

    test(
      'returns empty rankedRows when validateDay emits a blocking issue',
      () {
        final roster = RosterSnapshot(
          employees: <Employee>[activeEmp('e1', 'Nigar Əliyeva')],
        );
        final day = DayInput(
          rows: <RawSaleRow>[
            dataRow(
              rowIndex: 1,
              employeeName: 'Naməlum İşçi',
              amount: Money.fromMinorUnits(10000),
            ),
          ],
        );

        final result = buildRanking(day, roster, RatingSettings());

        expect(result.runDate, runDate);
        expect(result.rankedRows, isEmpty);
        expect(result.reconciliation, isNull);
        expect(result.canExport, isFalse);
        expect(
          result.issues.any(
            (i) => i.code == ValidationIssueCode.unresolvedEmployee,
          ),
          isTrue,
        );
      },
    );

    test(
      'breaks ties by employeeId ascending when total and displayName are identical',
      () {
        final roster = RosterSnapshot(
          employees: <Employee>[
            activeEmp('emp-2', 'Nigar Əliyeva', externalId: 'EXT-2'),
            inactiveEmp('emp-1', 'Nigar Əliyeva', externalId: 'EXT-1'),
          ],
        );
        final day = DayInput(
          rows: <RawSaleRow>[
            dataRow(
              rowIndex: 1,
              employeeExternalId: 'EXT-2',
              amount: Money.fromMinorUnits(75000),
            ),
            dataRow(
              rowIndex: 2,
              employeeExternalId: 'EXT-1',
              amount: Money.fromMinorUnits(75000),
            ),
          ],
        );

        final result = buildRanking(day, roster, RatingSettings());

        expect(result.rankedRows, hasLength(2));
        expect(result.rankedRows[0].rank, 1);
        expect(result.rankedRows[0].employeeId, 'emp-1');
        expect(result.rankedRows[1].rank, 1);
        expect(result.rankedRows[1].employeeId, 'emp-2');
      },
    );
  });

  group('computeGroupedRanking & rankValidatedDay', () {
    test(
      'throws ArgumentError if ApprovedSale references unknown employeeId',
      () {
        final validated = ValidatedDay(
          effectiveDate: runDate,
          approvedSales: <ApprovedSale>[
            ApprovedSale(
              rowIndex: 1,
              location: loc(1),
              employeeId: 'missing-id',
              date: runDate,
              status: 'approved',
              amount: Money.fromMinorUnits(1000),
            ),
          ],
          fileReportedTotal: null,
          rowAccounting: const RowAccounting(
            rowsRead: 1,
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

        expect(
          () => computeGroupedRanking(
            validated,
            RosterSnapshot(),
            RatingSettings(),
          ),
          throwsArgumentError,
        );
      },
    );

    test(
      'propagates MoneyOverflowException when summing exceeds maxMinorUnits',
      () {
        final roster = RosterSnapshot(
          employees: <Employee>[activeEmp('e1', 'Nigar Əliyeva')],
        );
        final day = DayInput(
          rows: <RawSaleRow>[
            dataRow(
              rowIndex: 1,
              employeeName: 'Nigar Əliyeva',
              amount: Money.fromMinorUnits(Money.maxMinorUnits),
            ),
            dataRow(
              rowIndex: 2,
              employeeName: 'Nigar Əliyeva',
              amount: Money.fromMinorUnits(1),
            ),
          ],
        );

        expect(
          () => buildRanking(day, roster, RatingSettings()),
          throwsA(isA<MoneyOverflowException>()),
        );
      },
    );

    test('returns unmodifiable non-empty list from rankValidatedDay', () {
      final roster = RosterSnapshot(
        employees: <Employee>[activeEmp('e1', 'Nigar Əliyeva')],
      );
      final validated = ValidatedDay(
        effectiveDate: runDate,
        approvedSales: <ApprovedSale>[
          ApprovedSale(
            rowIndex: 1,
            location: loc(1),
            employeeId: 'e1',
            date: runDate,
            status: 'approved',
            amount: Money.fromMinorUnits(5000),
          ),
        ],
        fileReportedTotal: null,
        rowAccounting: const RowAccounting(
          rowsRead: 1,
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

      final result = rankValidatedDay(validated, roster, RatingSettings());

      expect(result.reconciliation, isNull);
      expect(result.canExport, isFalse);
      expect(result.rankedRows, hasLength(1));
      expect(
        () => result.rankedRows.add(result.rankedRows.first),
        throwsUnsupportedError,
      );
    });
  });
}
