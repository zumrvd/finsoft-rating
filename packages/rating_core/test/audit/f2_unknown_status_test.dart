import 'package:rating_core/rating_core.dart';
import 'package:test/test.dart';

/// S14A F2: explicit excluded statuses and the blocking unknown-status gate
/// (A-007).
void main() {
  final runDate = LocalDate(2026, 12, 1);

  RawSaleRow row(int rowIndex, String? status, {int amount = 1000}) =>
      RawSaleRow(
        rowIndex: rowIndex,
        location: CellLocation(sheet: 'Satışlar', row: rowIndex, column: 'C'),
        kind: RowKind.data,
        date: runDate,
        employeeName: 'Elvin Məmmədov',
        status: status,
        amount: Money.fromMinorUnits(amount),
      );

  final roster = RosterSnapshot(
    employees: <Employee>[
      Employee(id: 'e1', fullName: 'Elvin Məmmədov', isActive: true),
    ],
  );

  group('RatingSettings.excludedStatuses', () {
    test('defaults to empty and normalizes tokens via buildStatusKey', () {
      expect(RatingSettings().excludedStatuses, isEmpty);
      final settings = RatingSettings(
        excludedStatuses: const <String>{' LƏĞV   EDİLİB ', 'Cancelled'},
      );
      expect(settings.excludedStatuses, <String>{'ləğv edilib', 'cancelled'});
      expect(() => settings.excludedStatuses.add('x'), throwsUnsupportedError);
    });

    test('rejects empty tokens and overlap with approvedStatuses', () {
      expect(
        () => RatingSettings(excludedStatuses: const <String>{'  '}),
        throwsArgumentError,
      );
      expect(
        () => RatingSettings(
          approvedStatuses: const <String>{'approved'},
          excludedStatuses: const <String>{'APPROVED '},
        ),
        throwsArgumentError,
      );
    });
  });

  group('unknownStatus gate', () {
    test('a status in neither list is BLOCKING and blocks canExport', () {
      final day = DayInput(
        selectedDate: runDate,
        rows: <RawSaleRow>[
          row(2, 'Approved'),
          row(3, 'Gözləmədə'),
          row(4, 'GÖZLƏMƏDƏ '),
        ],
      );
      final settings = RatingSettings(
        excludedStatuses: const <String>{'cancelled'},
      );

      final validated = validateDay(day, roster, settings);
      final unknown = validated.issues
          .where((i) => i.code == ValidationIssueCode.unknownStatus)
          .toList();
      expect(unknown, hasLength(1));
      expect(unknown.single.id, 'unknownStatus:gözləmədə');
      expect(unknown.single.severity, IssueSeverity.blocking);
      expect(unknown.single.isResolved, isFalse);
      expect(unknown.single.params, <String, String>{
        'status': 'gözləmədə',
        'count': '2',
        'sheet': 'Satışlar',
        'row': '3',
      });
      expect(
        unknown.single.location,
        CellLocation(sheet: 'Satışlar', row: 3, column: 'C'),
      );
      expect(unknown.single.rowIndex, 3);
      expect(validated.rowAccounting.isBalanced, isTrue);
      expect(validated.rowAccounting.rejectedCount, 2);
      expect(validated.statusExclusionCounts, isEmpty);

      final result = buildRanking(day, roster, settings);
      expect(result.canExport, isFalse);
      expect(result.reconciliation, isNull);
    });

    test('a confirmation resolution cannot clear an unknown status', () {
      final day = DayInput(
        selectedDate: runDate,
        rows: <RawSaleRow>[row(2, 'Approved'), row(3, 'Draft')],
      );
      final result = buildRanking(
        day,
        roster,
        RatingSettings(
          resolutions: <String, IssueResolution>{
            'unknownStatus:draft': IssueResolution(
              issueId: 'unknownStatus:draft',
              confirmed: true,
              reason: 'Yoxlanıldı',
              excludeRow: true,
            ),
          },
        ),
      );
      expect(result.canExport, isFalse);
      expect(
        result.issues
            .singleWhere((i) => i.id == 'unknownStatus:draft')
            .isResolved,
        isFalse,
      );
    });

    test('blank status (status column present) is an unknown status', () {
      final day = DayInput(
        selectedDate: runDate,
        rows: <RawSaleRow>[row(2, 'Approved'), row(3, null), row(4, '   ')],
      );
      final validated = validateDay(day, roster, RatingSettings());
      final unknown = validated.issues.singleWhere(
        (i) => i.code == ValidationIssueCode.unknownStatus,
      );
      expect(unknown.id, 'unknownStatus:');
      expect(unknown.params['status'], '');
      expect(unknown.params['count'], '2');
      expect(unknown.params['row'], '3');
      expect(validated.hasBlockingIssues, isTrue);
      expect(buildRanking(day, roster, RatingSettings()).canExport, isFalse);
    });

    test('distinct unknown keys get one issue each, sorted by key', () {
      final validated = validateDay(
        DayInput(
          selectedDate: runDate,
          rows: <RawSaleRow>[row(2, 'Zzz'), row(3, 'Aaa'), row(4, 'zzz')],
        ),
        roster,
        RatingSettings(),
      );
      final ids = validated.issues
          .where((i) => i.code == ValidationIssueCode.unknownStatus)
          .map((i) => '${i.id}|${i.params['count']}|${i.params['row']}')
          .toList();
      expect(ids, <String>['unknownStatus:aaa|1|3', 'unknownStatus:zzz|2|2']);
    });

    test('adding the status to excludedStatuses clears it and counts the row '
        'as excluded_status', () {
      final day = DayInput(
        selectedDate: runDate,
        rows: <RawSaleRow>[
          row(2, 'Approved', amount: 5000),
          row(3, 'Gözləmədə', amount: 7000),
          row(4, null, amount: 9000),
        ],
      );
      final settings = RatingSettings(
        excludedStatuses: const <String>{'gözləmədə'},
      );
      final stillBlank = validateDay(day, roster, settings);
      expect(stillBlank.issues.map((i) => i.id), contains('unknownStatus:'));
      expect(
        stillBlank.issues.map((i) => i.id),
        isNot(contains('unknownStatus:gözləmədə')),
      );

      final cleared = RatingSettings(
        excludedStatuses: const <String>{'gözləmədə'},
      );
      final noBlank = DayInput(
        selectedDate: runDate,
        rows: <RawSaleRow>[
          row(2, 'Approved', amount: 5000),
          row(3, 'GÖZLƏMƏDƏ', amount: 7000),
        ],
      );
      final result = buildRanking(noBlank, roster, cleared);
      expect(
        result.issues.any((i) => i.code == ValidationIssueCode.unknownStatus),
        isFalse,
      );
      expect(result.canExport, isTrue);
      final accounting = result.reconciliation!.rowAccounting;
      expect(accounting.isBalanced, isTrue);
      expect(accounting.approvedCount, 1);
      expect(accounting.excludedStatusCount, 1);
      expect(accounting.rejectedCount, 0);
      expect(result.statusExclusionCounts, <String, int>{'gözləmədə': 1});
      final info = result.issues.singleWhere(
        (i) => i.code == ValidationIssueCode.excludedByStatus,
      );
      expect(info.id, 'excludedByStatus:gözləmədə');
      expect(info.severity, IssueSeverity.info);
      expect(result.rankedRows.single.total, Money.fromMinorUnits(5000));
    });

    test(
      'missing status column keeps the confirmation path (no unknownStatus)',
      () {
        final validated = validateDay(
          DayInput(
            selectedDate: runDate,
            structuralFlags: StructuralFlags(missingStatusColumn: true),
            rows: <RawSaleRow>[row(2, null)],
          ),
          roster,
          RatingSettings(),
        );
        expect(
          validated.issues.any(
            (i) => i.code == ValidationIssueCode.unknownStatus,
          ),
          isFalse,
        );
        expect(validated.approvedSales.single.status, missingStatusColumnToken);
      },
    );
  });
}
