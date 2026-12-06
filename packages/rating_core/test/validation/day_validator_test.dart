import 'package:rating_core/rating_core.dart';
import 'package:test/test.dart';

void main() {
  final runDate = LocalDate(2026, 12, 1);
  final otherDate = LocalDate(2026, 11, 30);

  CellLocation loc(int row, [String? col]) =>
      CellLocation(sheet: 'Satışlar', row: row, column: col);

  Employee activeEmp(String id, String name, {String? externalId}) =>
      Employee(id: id, fullName: name, externalId: externalId, isActive: true);

  Employee inactiveEmp(String id, String name, {String? externalId}) =>
      Employee(id: id, fullName: name, externalId: externalId, isActive: false);

  RawSaleRow dataRow({
    required int rowIndex,
    LocalDate? date,
    String? rawDateText,
    String? employeeName = 'Elvin Məmmədov',
    String? employeeExternalId,
    String? saleId,
    String? status = 'Approved',
    Money? amount,
    MoneyParseFailureCode? parseFailureCode,
    bool hasUncachedFormula = false,
  }) => RawSaleRow(
    rowIndex: rowIndex,
    location: loc(rowIndex),
    kind: RowKind.data,
    date: date ?? runDate,
    rawDateText: rawDateText,
    employeeName: employeeName,
    employeeExternalId: employeeExternalId,
    saleId: saleId,
    status: status,
    amount: amount ?? Money.fromMinorUnits(10000),
    parseFailureCode: parseFailureCode,
    hasUncachedFormula: hasUncachedFormula,
  );

  RosterSnapshot sampleRoster() => RosterSnapshot(
    employees: <Employee>[
      activeEmp('e1', 'Elvin Məmmədov', externalId: 'EXT-001'),
      activeEmp('e2', 'İlkin Babayev', externalId: 'EXT-002'),
      inactiveEmp('e3', 'Nigar Həsənova', externalId: 'EXT-003'),
    ],
    aliases: <EmployeeAlias>[
      EmployeeAlias(id: 'a1', employeeId: 'e1', aliasName: 'Elvin Memmedov'),
      EmployeeAlias(id: 'a2', employeeId: 'e3', aliasName: 'Nigar H.'),
    ],
  );

  group('ApprovedSale & ValidatedDay', () {
    test('validates ApprovedSale constructor invariants', () {
      expect(
        () => ApprovedSale(
          rowIndex: 0,
          location: loc(1),
          employeeId: 'e1',
          date: runDate,
          status: 'approved',
          amount: Money.fromMinorUnits(100),
        ),
        throwsArgumentError,
      );
      expect(
        () => ApprovedSale(
          rowIndex: 1,
          location: loc(1),
          employeeId: '  ',
          date: runDate,
          status: 'approved',
          amount: Money.fromMinorUnits(100),
        ),
        throwsArgumentError,
      );
      expect(
        () => ApprovedSale(
          rowIndex: 1,
          location: loc(1),
          employeeId: 'e1',
          date: runDate,
          status: ' ',
          amount: Money.fromMinorUnits(100),
        ),
        throwsArgumentError,
      );
    });

    test(
      'ValidatedDay collections are unmodifiable and getters compute sums',
      () {
        final result = validateDay(
          DayInput(
            selectedDate: runDate,
            rows: <RawSaleRow>[
              dataRow(rowIndex: 2, amount: Money.fromMinorUnits(12500)),
              dataRow(
                rowIndex: 3,
                employeeName: 'Naməlum Şəxs',
                amount: Money.fromMinorUnits(5000),
              ),
            ],
          ),
          sampleRoster(),
          RatingSettings(
            resolutions: <String, IssueResolution>{
              'unresolvedEmployee:row:3': IssueResolution(
                issueId: 'unresolvedEmployee:row:3',
                confirmed: true,
                excludeRow: true,
                reason: 'Test əməliyyatı istisna edildi',
              ),
            },
          ),
        );

        expect(result.rowAccounting.isBalanced, isTrue);
        expect(result.approvedSales, hasLength(1));
        expect(result.userExcludedAmount, Money.fromMinorUnits(5000));
        expect(result.approvedInputSum, Money.fromMinorUnits(17500));
        expect(result.hasBlockingIssues, isFalse);
        expect(result.hasUnconfirmedIssues, isFalse);

        expect(
          () => result.approvedSales.add(result.approvedSales.first),
          throwsUnsupportedError,
        );
        expect(
          () => result.issues.add(
            ValidationIssue(
              id: 'x',
              code: ValidationIssueCode.blankRowsIgnored,
              severity: IssueSeverity.info,
            ),
          ),
          throwsUnsupportedError,
        );
        expect(
          () => result.statusExclusionCounts['pending'] = 1,
          throwsUnsupportedError,
        );
      },
    );
  });

  group('Clean runs & matching', () {
    test('clean single-date approved rows pass with zero issues', () {
      final input = DayInput(
        rows: <RawSaleRow>[
          dataRow(
            rowIndex: 2,
            employeeName: '  elvin   Məmmədov ',
            saleId: ' S-100 ',
            status: ' APPROVED ',
            amount: Money.fromMinorUnits(12550),
          ),
          dataRow(
            rowIndex: 3,
            employeeName: 'ILKIN BABAYEV',
            saleId: '   ',
            status: 'approved',
            amount: Money.fromMinorUnits(7450),
          ),
          dataRow(
            rowIndex: 4,
            employeeName: 'Elvin Memmedov',
            saleId: 'S-101',
            amount: Money.fromMinorUnits(3000),
          ),
        ],
      );

      final result = validateDay(input, sampleRoster(), RatingSettings());

      expect(result.rowAccounting.isBalanced, isTrue);
      expect(result.rowAccounting.rowsRead, 3);
      expect(result.rowAccounting.approvedCount, 3);
      expect(result.effectiveDate, runDate);
      expect(result.issues, isEmpty);
      expect(result.hasBlockingIssues, isFalse);
      expect(result.hasUnconfirmedIssues, isFalse);
      expect(result.approvedSales[0].employeeId, 'e1');
      expect(result.approvedSales[0].saleId, 'S-100');
      expect(result.approvedSales[1].employeeId, 'e2');
      expect(result.approvedSales[1].saleId, isNull);
      expect(result.approvedSales[2].employeeId, 'e1');
      expect(result.approvedInputSum, Money.fromMinorUnits(23000));
    });

    test('produces deterministic issue IDs across repeated invocations', () {
      final input = DayInput(
        structuralFlags: StructuralFlags(
          hiddenSheets: const <String>['Gizli'],
          activeFilters: true,
        ),
        rows: <RawSaleRow>[
          dataRow(
            rowIndex: 2,
            employeeName: 'Naməlum',
            amount: Money.fromMinorUnits(1000),
          ),
          dataRow(
            rowIndex: 3,
            employeeName: 'Elvin Məmmədov',
            amount: Money.fromMinorUnits(-500),
          ),
        ],
      );

      final first = validateDay(input, sampleRoster(), RatingSettings());
      final second = validateDay(input, sampleRoster(), RatingSettings());

      expect(first.rowAccounting.isBalanced, isTrue);
      expect(second.rowAccounting.isBalanced, isTrue);
      expect(
        first.issues.map((i) => i.id).toList(),
        second.issues.map((i) => i.id).toList(),
      );
      expect(
        first.issues.map((i) => i.id),
        containsAll(<String>[
          'hiddenStructure:global',
          'activeFilterOrMergedCells:global',
          'unresolvedEmployee:row:2',
          'negativeAmount:row:3',
        ]),
      );
    });
  });

  group('Status & date filtering', () {
    test('excludes non-approved statuses sorted by token without summing', () {
      final input = DayInput(
        rows: <RawSaleRow>[
          dataRow(
            rowIndex: 2,
            status: 'Approved',
            amount: Money.fromMinorUnits(5000),
          ),
          dataRow(
            rowIndex: 3,
            status: ' Pending ',
            amount: Money.fromMinorUnits(999999),
          ),
          dataRow(
            rowIndex: 4,
            status: 'Cancelled',
            amount: Money.fromMinorUnits(1000),
          ),
          dataRow(
            rowIndex: 5,
            status: 'pending',
            amount: Money.fromMinorUnits(2000),
          ),
          dataRow(
            rowIndex: 6,
            status: null,
            amount: Money.fromMinorUnits(3000),
          ),
        ],
      );

      // S14A F2 (A-007): only explicitly excluded statuses are info; the
      // blank status (row 6) is now a blocking unknownStatus.
      final result = validateDay(
        input,
        sampleRoster(),
        RatingSettings(
          excludedStatuses: const <String>{'pending', 'cancelled'},
        ),
      );

      expect(result.rowAccounting.isBalanced, isTrue);
      expect(result.rowAccounting.approvedCount, 1);
      expect(result.rowAccounting.excludedStatusCount, 3);
      expect(result.rowAccounting.rejectedCount, 1);
      expect(result.statusExclusionCounts, <String, int>{
        'cancelled': 1,
        'pending': 2,
      });
      expect(
        result.issues
            .singleWhere((i) => i.code == ValidationIssueCode.unknownStatus)
            .id,
        'unknownStatus:',
      );

      final statusIssues = result.issues
          .where((i) => i.code == ValidationIssueCode.excludedByStatus)
          .toList();
      expect(statusIssues.map((i) => i.id).toList(), <String>[
        'excludedByStatus:cancelled',
        'excludedByStatus:pending',
      ]);
      expect(
        statusIssues.every((i) => i.severity == IssueSeverity.info),
        isTrue,
      );
    });

    test('multiple dates without selectedDate blocks and balances rows', () {
      final input = DayInput(
        rows: <RawSaleRow>[
          dataRow(rowIndex: 2, date: runDate),
          dataRow(rowIndex: 3, date: otherDate),
        ],
      );

      final result = validateDay(input, sampleRoster(), RatingSettings());

      expect(result.rowAccounting.isBalanced, isTrue);
      expect(result.effectiveDate, isNull);
      expect(result.rowAccounting.rejectedCount, 2);
      expect(result.hasBlockingIssues, isTrue);
      final issue = result.issues.singleWhere(
        (i) => i.code == ValidationIssueCode.multipleDatesPresent,
      );
      expect(issue.id, 'multipleDatesPresent:global');
      expect(issue.severity, IssueSeverity.blocking);
      expect(issue.params['dates'], '2026-11-30, 2026-12-01');
    });

    test('multiple dates with selectedDate filters non-matching dates', () {
      final input = DayInput(
        selectedDate: runDate,
        rows: <RawSaleRow>[
          dataRow(
            rowIndex: 2,
            date: runDate,
            amount: Money.fromMinorUnits(4000),
          ),
          dataRow(
            rowIndex: 3,
            date: otherDate,
            amount: Money.fromMinorUnits(9000),
          ),
        ],
      );

      final result = validateDay(input, sampleRoster(), RatingSettings());

      expect(result.rowAccounting.isBalanced, isTrue);
      expect(result.effectiveDate, runDate);
      expect(result.rowAccounting.approvedCount, 1);
      expect(result.rowAccounting.excludedDateCount, 1);
      final issue = result.issues.singleWhere(
        (i) => i.code == ValidationIssueCode.excludedByDate,
      );
      expect(issue.id, 'excludedByDate:global');
      expect(issue.severity, IssueSeverity.info);
      expect(issue.params['count'], '1');
      expect(issue.params['effectiveDate'], '2026-12-01');
    });
  });

  group('Row structure, formula, date, and amount failures', () {
    test(
      'flags unparseable amount, uncached formula, invalid date, and invalidStructure',
      () {
        final input = DayInput(
          selectedDate: runDate,
          rows: <RawSaleRow>[
            RawSaleRow(
              rowIndex: 2,
              location: loc(2, 'D'),
              kind: RowKind.data,
              date: runDate,
              employeeName: 'Elvin Məmmədov',
              status: 'approved',
              amount: null,
              parseFailureCode: MoneyParseFailureCode.tooManyDecimalDigits,
            ),
            RawSaleRow(
              rowIndex: 3,
              location: loc(3, 'D'),
              kind: RowKind.data,
              date: runDate,
              employeeName: 'Elvin Məmmədov',
              status: 'approved',
              amount: null,
              hasUncachedFormula: true,
            ),
            RawSaleRow(
              rowIndex: 4,
              location: loc(4, 'A'),
              kind: RowKind.data,
              date: null,
              rawDateText: '99/99/2026',
              employeeName: 'Elvin Məmmədov',
              status: 'approved',
              amount: Money.fromMinorUnits(1000),
              hasUncachedFormula: true,
            ),
            RawSaleRow(
              rowIndex: 5,
              location: loc(5, 'A'),
              kind: RowKind.data,
              date: null,
              rawDateText: null,
              employeeName: 'Elvin Məmmədov',
              status: 'approved',
              amount: Money.fromMinorUnits(1000),
              hasUncachedFormula: true,
            ),
            RawSaleRow(
              rowIndex: 6,
              location: loc(6),
              kind: RowKind.invalidStructure,
            ),
            RawSaleRow(
              rowIndex: 7,
              location: loc(7),
              kind: RowKind.invalidStructure,
              hasUncachedFormula: true,
            ),
            RawSaleRow(
              rowIndex: 8,
              location: loc(8),
              kind: RowKind.invalidStructure,
              parseFailureCode: MoneyParseFailureCode.invalidCharacter,
            ),
          ],
        );

        final result = validateDay(input, sampleRoster(), RatingSettings());

        expect(result.rowAccounting.isBalanced, isTrue);
        expect(result.rowAccounting.rejectedCount, 7);
        expect(result.hasBlockingIssues, isTrue);
        expect(result.issues.map((i) => i.id), <String>[
          'invalidRowStructure:row:6',
          'uncachedFormula:row:7',
          'unparseableAmount:row:8',
          'unparseableDate:row:4',
          'uncachedFormula:row:5',
          'unparseableAmount:row:2',
          'uncachedFormula:row:3',
        ]);
        expect(
          result.issues
              .firstWhere((i) => i.id == 'unparseableAmount:row:2')
              .params['parseFailureCode'],
          MoneyParseFailureCode.tooManyDecimalDigits.name,
        );
        expect(
          result.issues
              .firstWhere((i) => i.id == 'unparseableAmount:row:2')
              .location,
          loc(2, 'D'),
        );
      },
    );

    test('flags missingEmployeeName and employeeNameTooLong', () {
      final longName = 'A' * (maxEmployeeNameLength + 1);
      final input = DayInput(
        rows: <RawSaleRow>[
          dataRow(rowIndex: 2, employeeName: '   '),
          dataRow(rowIndex: 3, employeeName: longName),
        ],
      );

      final result = validateDay(input, sampleRoster(), RatingSettings());

      expect(result.rowAccounting.isBalanced, isTrue);
      expect(result.rowAccounting.rejectedCount, 2);
      expect(result.issues.map((i) => i.id), <String>[
        'missingEmployeeName:row:2',
        'employeeNameTooLong:row:3',
      ]);
    });

    test(
      'all data rows having unparseableDate without selectedDate balances and blocks',
      () {
        final input = DayInput(
          rows: <RawSaleRow>[
            RawSaleRow(
              rowIndex: 2,
              location: loc(2, 'A'),
              kind: RowKind.data,
              date: null,
              rawDateText: 'bad',
              employeeName: 'Elvin Məmmədov',
              status: 'approved',
              amount: Money.fromMinorUnits(1000),
            ),
          ],
        );

        final result = validateDay(input, sampleRoster(), RatingSettings());

        expect(result.rowAccounting.isBalanced, isTrue);
        expect(result.effectiveDate, isNull);
        expect(result.hasBlockingIssues, isTrue);
        expect(result.issues.single.id, 'unparseableDate:row:2');
      },
    );
  });

  group('Employee resolution, ambiguity, inactive, and operator resolutions', () {
    test(
      'externalId resolves directly and does not fall back to name on miss',
      () {
        final input = DayInput(
          rows: <RawSaleRow>[
            dataRow(
              rowIndex: 2,
              employeeExternalId: ' EXT-001 ',
              employeeName: 'Tam Başqa Ad',
              amount: Money.fromMinorUnits(2500),
            ),
            dataRow(
              rowIndex: 3,
              employeeExternalId: 'EXT-999',
              employeeName: 'Elvin Məmmədov',
              amount: Money.fromMinorUnits(3500),
            ),
          ],
        );

        final result = validateDay(input, sampleRoster(), RatingSettings());

        expect(result.rowAccounting.isBalanced, isTrue);
        expect(result.rowAccounting.approvedCount, 1);
        expect(result.rowAccounting.rejectedCount, 1);
        expect(result.approvedSales.single.employeeId, 'e1');
        final unresolved = result.issues.singleWhere(
          (i) => i.code == ValidationIssueCode.unresolvedEmployee,
        );
        expect(unresolved.id, 'unresolvedEmployee:row:3');
        expect(unresolved.params['externalId'], 'EXT-999');
        expect(unresolved.params['amount'], '35.00');
        expect(unresolved.params['row'], '3');
      },
    );

    test('detects roster duplicate active nameKey and ambiguous alias', () {
      final badRoster = RosterSnapshot(
        employees: <Employee>[
          activeEmp('e1', 'Aysel Quliyeva'),
          activeEmp('e2', 'AYSEL QULİYEVA'),
          activeEmp('e3', 'Rəşad Əliyev'),
          activeEmp('e4', 'Kamran Vəliyev'),
        ],
        aliases: <EmployeeAlias>[
          EmployeeAlias(id: 'a1', employeeId: 'e3', aliasName: 'Rəşad'),
          EmployeeAlias(id: 'a2', employeeId: 'e4', aliasName: 'Rəşad'),
        ],
      );

      final result = validateDay(
        DayInput(selectedDate: runDate),
        badRoster,
        RatingSettings(),
      );

      expect(result.rowAccounting.isBalanced, isTrue);
      expect(result.hasBlockingIssues, isTrue);
      expect(
        result.issues.map((i) => i.id),
        containsAll(<String>[
          'ambiguousEmployeeMatch:roster:aysel quliyeva',
          'ambiguousEmployeeMatch:roster:rəşad',
        ]),
      );
    });

    test(
      'detects row-level ambiguity for externalId, active alias collision, and inactive collision',
      () {
        final roster = RosterSnapshot(
          employees: <Employee>[
            activeEmp('e1', 'Elvin Məmmədov', externalId: 'DUP-EXT'),
            activeEmp('e2', 'Kamran Vəliyev', externalId: 'DUP-EXT'),
            activeEmp('e3', 'Nigar Həsənova'),
            activeEmp('e4', 'Leyla Abbasova'),
            inactiveEmp('e5', 'Fərid Əliyev'),
            inactiveEmp('e6', 'FƏRİD ƏLİYEV'),
          ],
          aliases: <EmployeeAlias>[
            EmployeeAlias(
              id: 'a1',
              employeeId: 'e4',
              aliasName: 'Nigar Həsənova',
            ),
          ],
        );

        final input = DayInput(
          rows: <RawSaleRow>[
            dataRow(
              rowIndex: 2,
              employeeExternalId: 'DUP-EXT',
              employeeName: 'X',
            ),
            dataRow(rowIndex: 3, employeeName: 'Nigar Həsənova'),
            dataRow(rowIndex: 4, employeeName: 'Fərid Əliyev'),
          ],
        );

        final result = validateDay(input, roster, RatingSettings());

        expect(result.rowAccounting.isBalanced, isTrue);
        expect(result.rowAccounting.rejectedCount, 3);
        // S14A F4: e3's name colliding with e4's alias is now also detected
        // at roster level.
        expect(result.issues.map((i) => i.id), <String>[
          'ambiguousEmployeeMatch:roster:nigar həsənova',
          'ambiguousEmployeeMatch:row:2',
          'ambiguousEmployeeMatch:row:3',
          'ambiguousEmployeeMatch:row:4',
        ]);
      },
    );

    test(
      'unresolvedEmployee supports mappedEmployeeId only when confirmed and valid',
      () {
        final input = DayInput(
          rows: <RawSaleRow>[
            dataRow(
              rowIndex: 2,
              employeeName: 'Elvin M.',
              amount: Money.fromMinorUnits(1000),
            ),
            dataRow(
              rowIndex: 3,
              employeeName: 'Elvin X.',
              amount: Money.fromMinorUnits(2000),
            ),
            dataRow(
              rowIndex: 4,
              employeeName: 'Elvin Y.',
              amount: Money.fromMinorUnits(3000),
            ),
          ],
        );

        final result = validateDay(
          input,
          sampleRoster(),
          RatingSettings(
            resolutions: <String, IssueResolution>{
              'unresolvedEmployee:row:2': IssueResolution(
                issueId: 'unresolvedEmployee:row:2',
                confirmed: true,
                mappedEmployeeId: 'e1',
                reason: 'Əllə uyğunlaşdırıldı',
              ),
              'unresolvedEmployee:row:3': IssueResolution(
                issueId: 'unresolvedEmployee:row:3',
                confirmed: false,
                mappedEmployeeId: 'e1',
              ),
              'unresolvedEmployee:row:4': IssueResolution(
                issueId: 'unresolvedEmployee:row:4',
                confirmed: true,
                mappedEmployeeId: 'missing-id',
              ),
            },
          ),
        );

        expect(result.rowAccounting.isBalanced, isTrue);
        expect(result.rowAccounting.approvedCount, 1);
        expect(result.rowAccounting.rejectedCount, 2);
        expect(result.approvedSales.single.employeeId, 'e1');
        // S14A F3 (D-021): the valid mapping on row 2 stays as a resolved
        // trace issue; rows 3 and 4 stay unresolved.
        expect(result.issues.map((i) => i.id), <String>[
          'unresolvedEmployee:row:2',
          'unresolvedEmployee:row:3',
          'unresolvedEmployee:row:4',
        ]);
        expect(result.issues.map((i) => i.isResolved), <bool>[
          true,
          false,
          false,
        ]);
      },
    );

    test(
      'inactive employee via externalId, nameKey, and alias emits inactiveEmployeeWithSales',
      () {
        final input = DayInput(
          rows: <RawSaleRow>[
            dataRow(
              rowIndex: 2,
              employeeExternalId: 'EXT-003',
              amount: Money.fromMinorUnits(1000),
            ),
            dataRow(
              rowIndex: 3,
              employeeName: 'Nigar Həsənova',
              amount: Money.fromMinorUnits(2000),
            ),
            dataRow(
              rowIndex: 4,
              employeeName: 'Nigar H.',
              amount: Money.fromMinorUnits(3000),
            ),
          ],
        );

        final result = validateDay(
          input,
          sampleRoster(),
          RatingSettings(
            resolutions: <String, IssueResolution>{
              'inactiveEmployeeWithSales:row:2': IssueResolution(
                issueId: 'inactiveEmployeeWithSales:row:2',
                confirmed: true,
                reason: 'Arxiv əməkdaşı təsdiqləndi',
              ),
              'inactiveEmployeeWithSales:row:4': IssueResolution(
                issueId: 'inactiveEmployeeWithSales:row:4',
                confirmed: true,
                excludeRow: true,
                reason: 'Passiv əməkdaş sətri istisna edildi',
              ),
            },
          ),
        );

        expect(result.rowAccounting.isBalanced, isTrue);
        expect(result.rowAccounting.approvedCount, 2);
        expect(result.rowAccounting.userExcludedCount, 1);
        expect(result.userExcludedAmount, Money.fromMinorUnits(3000));
        expect(result.hasUnconfirmedIssues, isTrue);

        final row2Issue = result.issues.firstWhere(
          (i) => i.id == 'inactiveEmployeeWithSales:row:2',
        );
        final row3Issue = result.issues.firstWhere(
          (i) => i.id == 'inactiveEmployeeWithSales:row:3',
        );
        final row4Issue = result.issues.firstWhere(
          (i) => i.id == 'inactiveEmployeeWithSales:row:4',
        );
        expect(row2Issue.isResolved, isTrue);
        expect(row3Issue.isResolved, isFalse);
        expect(row4Issue.isResolved, isTrue);
        expect(
          result.issues.any(
            (i) => i.id == 'userExcludedRow:row:4' && i.isResolved,
          ),
          isTrue,
        );
      },
    );
  });

  group('Amount flags & duplicate rules', () {
    test(
      'flags negative, zero (when enabled), and over-ceiling rows and requires non-empty reason',
      () {
        final input = DayInput(
          rows: <RawSaleRow>[
            dataRow(rowIndex: 2, amount: Money.fromMinorUnits(-500)),
            dataRow(rowIndex: 3, amount: Money.zero),
            dataRow(rowIndex: 4, amount: Money.fromMinorUnits(15000)),
            dataRow(rowIndex: 5, amount: Money.fromMinorUnits(-100)),
          ],
        );

        final settings = RatingSettings(
          perRowCeiling: Money.fromMinorUnits(10000),
          flagZeroAmounts: true,
          resolutions: <String, IssueResolution>{
            'negativeAmount:row:2': IssueResolution(
              issueId: 'negativeAmount:row:2',
              confirmed: true,
              reason: '   ',
            ),
            'zeroAmount:row:3': IssueResolution(
              issueId: 'zeroAmount:row:3',
              confirmed: true,
              reason: 'Sıfır məbləğ təsdiqləndi',
            ),
            'overRowCeiling:row:4': IssueResolution(
              issueId: 'overRowCeiling:row:4',
              confirmed: true,
              excludeRow: true,
              reason: 'Limitdən yuxarı səhv sətir',
            ),
            'negativeAmount:row:5': IssueResolution(
              issueId: 'negativeAmount:row:5',
              confirmed: true,
              excludeRow: true,
              reason: 'Qaytarma sətri çıxarıldı',
            ),
          },
        );

        final result = validateDay(input, sampleRoster(), settings);

        expect(result.rowAccounting.isBalanced, isTrue);
        expect(result.rowAccounting.approvedCount, 2);
        expect(result.rowAccounting.userExcludedCount, 2);
        expect(result.userExcludedAmount, Money.fromMinorUnits(14900));
        expect(result.hasUnconfirmedIssues, isTrue);

        expect(
          result.issues
              .firstWhere((i) => i.id == 'negativeAmount:row:2')
              .isResolved,
          isFalse,
        );
        expect(
          result.issues
              .firstWhere((i) => i.id == 'zeroAmount:row:3')
              .isResolved,
          isTrue,
        );
        expect(
          result.issues
              .firstWhere((i) => i.id == 'overRowCeiling:row:4')
              .isResolved,
          isTrue,
        );
        expect(
          result.issues
              .firstWhere((i) => i.id == 'userExcludedRow:row:4')
              .isResolved,
          isTrue,
        );
      },
    );

    test(
      'zeroAmount respects flagZeroAmounts: false and excludeRow works on zeroAmount',
      () {
        final input = DayInput(
          rows: <RawSaleRow>[dataRow(rowIndex: 2, amount: Money.zero)],
        );

        final noFlag = validateDay(
          input,
          sampleRoster(),
          RatingSettings(flagZeroAmounts: false),
        );
        expect(noFlag.rowAccounting.isBalanced, isTrue);
        expect(noFlag.issues, isEmpty);
        expect(noFlag.rowAccounting.approvedCount, 1);

        final excludedZero = validateDay(
          input,
          sampleRoster(),
          RatingSettings(
            flagZeroAmounts: true,
            resolutions: <String, IssueResolution>{
              'zeroAmount:row:2': IssueResolution(
                issueId: 'zeroAmount:row:2',
                confirmed: true,
                excludeRow: true,
                reason: 'Sıfır sətir çıxarıldı',
              ),
            },
          ),
        );
        expect(excludedZero.rowAccounting.isBalanced, isTrue);
        expect(excludedZero.rowAccounting.userExcludedCount, 1);
        expect(excludedZero.hasUnconfirmedIssues, isFalse);
      },
    );

    test(
      'repeated saleId blocks even if negativeAmount had excludeRow, while duplicate-looking row needsConfirmation',
      () {
        final input = DayInput(
          rows: <RawSaleRow>[
            dataRow(
              rowIndex: 2,
              saleId: 'S-1',
              amount: Money.fromMinorUnits(5000),
            ),
            dataRow(
              rowIndex: 3,
              saleId: ' S-1 ',
              amount: Money.fromMinorUnits(-500),
            ),
            dataRow(
              rowIndex: 4,
              saleId: 'S-2',
              amount: Money.fromMinorUnits(5000),
            ),
            dataRow(
              rowIndex: 5,
              saleId: 'S-3',
              amount: Money.fromMinorUnits(5000),
            ),
          ],
        );

        final result = validateDay(
          input,
          sampleRoster(),
          RatingSettings(
            resolutions: <String, IssueResolution>{
              'negativeAmount:row:3': IssueResolution(
                issueId: 'negativeAmount:row:3',
                confirmed: true,
                excludeRow: true,
                reason: 'Çıxarılmağa cəhd',
              ),
              'possibleDuplicateRow:row:4': IssueResolution(
                issueId: 'possibleDuplicateRow:row:4',
                confirmed: true,
                reason: 'İki ayrı satışdır',
              ),
              'possibleDuplicateRow:row:5': IssueResolution(
                issueId: 'possibleDuplicateRow:row:5',
                confirmed: true,
                excludeRow: true,
                reason: 'Təkrar sətir silindi',
              ),
            },
          ),
        );

        expect(result.rowAccounting.isBalanced, isTrue);
        expect(result.rowAccounting.approvedCount, 2);
        expect(result.rowAccounting.rejectedCount, 1);
        expect(result.rowAccounting.userExcludedCount, 1);
        expect(result.userExcludedAmount, Money.fromMinorUnits(5000));
        expect(result.hasBlockingIssues, isTrue);
        expect(result.hasUnconfirmedIssues, isFalse);

        final repeated = result.issues.singleWhere(
          (i) => i.code == ValidationIssueCode.repeatedSaleId,
        );
        expect(repeated.id, 'repeatedSaleId:row:3');
        expect(repeated.params['firstRow'], '2');

        final dup4 = result.issues.singleWhere(
          (i) => i.id == 'possibleDuplicateRow:row:4',
        );
        expect(dup4.params['firstRow'], '2');
        expect(dup4.isResolved, isTrue);

        expect(
          result.issues.any(
            (i) => i.id == 'userExcludedRow:row:5' && i.isResolved,
          ),
          isTrue,
        );
      },
    );
  });

  group('Structural gates, total rows, blanks, and empty files', () {
    test(
      'handles hidden structure, filters, merged cells, and missing status column',
      () {
        final input = DayInput(
          structuralFlags: StructuralFlags(
            hiddenSheets: const <String>['Arxiv'],
            hiddenRows: const <int>[10],
            hiddenColumns: const <String>['F'],
            activeFilters: true,
            mergedCellsInData: true,
            missingStatusColumn: true,
          ),
          rows: <RawSaleRow>[
            dataRow(
              rowIndex: 2,
              status: null,
              amount: Money.fromMinorUnits(4200),
            ),
          ],
        );

        final unconfirmed = validateDay(
          input,
          sampleRoster(),
          RatingSettings(),
        );
        expect(unconfirmed.rowAccounting.isBalanced, isTrue);
        expect(unconfirmed.hasBlockingIssues, isFalse);
        expect(unconfirmed.hasUnconfirmedIssues, isTrue);
        expect(
          unconfirmed.approvedSales.single.status,
          missingStatusColumnToken,
        );

        final confirmed = validateDay(
          input,
          sampleRoster(),
          RatingSettings(
            resolutions: <String, IssueResolution>{
              'hiddenStructure:global': IssueResolution(
                issueId: 'hiddenStructure:global',
                confirmed: true,
                reason: 'Gizli vərəq yoxlanıldı',
              ),
              'activeFilterOrMergedCells:global': IssueResolution(
                issueId: 'activeFilterOrMergedCells:global',
                confirmed: true,
                reason: 'Filtr təsdiqləndi',
              ),
              'missingStatusColumn:global': IssueResolution(
                issueId: 'missingStatusColumn:global',
                confirmed: true,
                reason: 'Status sütunu yoxdur, hamısı təsdiqləndi',
              ),
            },
          ),
        );
        expect(confirmed.rowAccounting.isBalanced, isTrue);
        expect(confirmed.hasUnconfirmedIssues, isFalse);
      },
    );

    test('empty file behaves differently with and without selectedDate', () {
      final withoutDate = validateDay(
        DayInput(),
        sampleRoster(),
        RatingSettings(),
      );
      expect(withoutDate.rowAccounting.isBalanced, isTrue);
      expect(withoutDate.hasBlockingIssues, isTrue);
      expect(withoutDate.issues.map((i) => i.id), <String>[
        'emptyDataFile:global',
        'missingDateSelection:global',
      ]);

      final withDate = validateDay(
        DayInput(selectedDate: runDate),
        sampleRoster(),
        RatingSettings(
          resolutions: <String, IssueResolution>{
            'emptyDataFile:global': IssueResolution(
              issueId: 'emptyDataFile:global',
              confirmed: true,
              reason: 'Boş gün təsdiqləndi',
            ),
          },
        ),
      );
      expect(withDate.rowAccounting.isBalanced, isTrue);
      expect(withDate.effectiveDate, runDate);
      expect(withDate.hasBlockingIssues, isFalse);
      expect(withDate.hasUnconfirmedIssues, isFalse);
    });

    test(
      'handles blank rows and consistent/conflicting/invalid total rows',
      () {
        final input = DayInput(
          rows: <RawSaleRow>[
            RawSaleRow(rowIndex: 2, location: loc(2), kind: RowKind.blank),
            dataRow(rowIndex: 3, amount: Money.fromMinorUnits(5000)),
            RawSaleRow(
              rowIndex: 4,
              location: loc(4),
              kind: RowKind.totalOrSubtotal,
              amount: Money.fromMinorUnits(5000),
            ),
            RawSaleRow(
              rowIndex: 5,
              location: loc(5),
              kind: RowKind.totalOrSubtotal,
              amount: Money.fromMinorUnits(6000),
            ),
            RawSaleRow(
              rowIndex: 6,
              location: loc(6),
              kind: RowKind.totalOrSubtotal,
              hasUncachedFormula: true,
            ),
            RawSaleRow(
              rowIndex: 7,
              location: loc(7),
              kind: RowKind.totalOrSubtotal,
              parseFailureCode: MoneyParseFailureCode.emptyInput,
            ),
          ],
        );

        final result = validateDay(input, sampleRoster(), RatingSettings());

        expect(result.rowAccounting.isBalanced, isTrue);
        expect(result.rowAccounting.blankCount, 1);
        expect(result.rowAccounting.totalRowCount, 4);
        expect(result.rowAccounting.approvedCount, 1);
        expect(result.fileReportedTotal, Money.fromMinorUnits(5000));
        expect(result.hasBlockingIssues, isTrue);
        expect(
          result.issues.map((i) => i.id),
          containsAll(<String>[
            'blankRowsIgnored:global',
            'totalRowsExcluded:global',
            'totalRowMismatch:row:5',
            'uncachedFormula:row:6',
            'unparseableAmount:row:7',
          ]),
        );
      },
    );
  });
}
