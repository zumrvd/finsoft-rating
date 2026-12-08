import 'package:finsoft_rating/application/review/review_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';

/// The guide's mock day (DESIGN.md Step 4) in roster spelling (A-018):
/// fictional names and amounts only.
const _names = [
  'aysel. mammadova',
  'chinare. babayeva',
  'elchin. huseynov',
  'gunel. gasimova',
  'ilkin. rzayev',
  'leyla. isgenderova',
  'nigar. aliyeva',
  'orkhan. hasanov',
  'ramin. ahmadov',
  'shafa. nabiyeva',
  'tural. guliyev',
  'ulvi. jafarov',
];

final _day = LocalDate.tryParse('2026-12-02')!;

RawSaleRow _row(int i, String date, String name, int minor) => RawSaleRow(
  rowIndex: i + 2,
  location: CellLocation(sheet: 'Sheet1', row: i + 2),
  kind: RowKind.data,
  date: LocalDate.tryParse(date)!,
  rawDateText: date,
  employeeName: name,
  status: 'approved',
  amount: Money.fromMinorUnits(minor),
);

final _rows = [
  _row(0, '2026-12-02', 'nigar. aliyeva', 182050),
  _row(1, '2026-12-02', 'nigar. aliyeva', 160000),
  _row(2, '2026-12-02', 'elchin. huseynov', 210000),
  _row(3, '2026-12-02', 'gunel. gasimova', 210000),
  _row(4, '2026-12-02', 'ilkin. rzayev', 95000),
  _row(5, '2026-12-01', 'tural. guliyev', 50000),
  _row(6, '2026-12-02', 'aysel. mammadova', 30000),
];

final _roster = RosterSnapshot(
  employees: [
    for (var i = 0; i < _names.length; i++)
      Employee(id: 'e$i', fullName: _names[i], isActive: true),
  ],
);

ReviewModel _model() {
  final input = DayInput(selectedDate: _day, rows: _rows);
  final settings = RatingSettings(approvedStatuses: const {'approved'});
  final ranking = buildRanking(input, _roster, settings);
  expect(ranking.canExport, isTrue);
  final approved = <String, List<int>>{};
  for (final sale in validateDay(input, _roster, settings).approvedSales) {
    (approved[sale.employeeId] ??= []).add(sale.rowIndex);
  }
  return ReviewModel.build(
    dataRows: _rows,
    rankedRows: ranking.rankedRows,
    approvedRowsByEmployee: approved,
    roster: _roster,
    runDate: _day,
  );
}

int _idx(ReviewSession s, String name) =>
    s.model.right.indexWhere((r) => r.displayName == name);

List<String> _names0(ReviewSession s, Iterable<int> rows) => [
  for (final i in rows) s.model.right[i].displayName,
];

const _zeroOrder = [
  'chinare. babayeva',
  'leyla. isgenderova',
  'orkhan. hasanov',
  'ramin. ahmadov',
  'shafa. nabiyeva',
  'ulvi. jafarov',
];

/// The guide's start: gunel. gasimova shown as 2,010.00 (red).
ReviewSession _withRed() {
  final s = ReviewSession.start(_model());
  final step = s.editShown(
    _idx(s, 'gunel. gasimova'),
    Money.fromMinorUnits(201000),
  );
  expect(step.event?.code, ReviewEventCode.cellEdited);
  return step.session.select(_idx(step.session, 'gunel. gasimova'));
}

void main() {
  group('ReviewModel.build', () {
    test('right rows follow the ranking; left rows link to original rows', () {
      final m = _model();
      expect(m.right.map((r) => r.displayName).toList(), [
        'nigar. aliyeva',
        'elchin. huseynov',
        'gunel. gasimova',
        'ilkin. rzayev',
        'aysel. mammadova',
        'chinare. babayeva',
        'leyla. isgenderova',
        'orkhan. hasanov',
        'ramin. ahmadov',
        'shafa. nabiyeva',
        'tural. guliyev',
        'ulvi. jafarov',
      ]);
      expect(m.right[0].leftRows, [0, 1]);
      expect(m.right[0].reason, isNull);
      expect(m.right[4].leftRows, [6]);
      final tural = m.right[10];
      expect(tural.leftRows, [5], reason: 'linked to its other-date row');
      expect(tural.reason, ReviewReason.otherDate);
      expect(m.right[5].reason, ReviewReason.noSales);
      expect(m.right[5].leftRows, isEmpty);
      expect(m.expectedTotal, Money.fromMinorUnits(887050));
      expect(m.left, hasLength(7));
    });
  });

  group('ReviewSession', () {
    test('starts with the queue: other-date row, then no-sales rows', () {
      final s = ReviewSession.start(_model());
      expect(_names0(s, s.queue), ['tural. guliyev', ..._zeroOrder]);
      expect(s.initialQueueLength, 7);
      expect(s.current, _idx(s, 'tural. guliyev'));
      expect(s.unresolvedWarnCount, 7);
      expect(s.unresolvedRedCount, 0);
      expect(s.progressDone, 0);
      expect(s.canFinish, isFalse);
      expect(s.shownTotal, Money.fromMinorUnits(887050));
    });

    test('an edited total makes the row red and first in the queue', () {
      final s = _withRed();
      final g = _idx(s, 'gunel. gasimova');
      expect(s.kind(g), ReviewKind.red);
      expect(s.queue.first, g);
      expect(s.unresolvedRedCount, 1);
      expect(s.shownTotal, Money.fromMinorUnits(878050));
      expect(s.rank(g), 3, reason: '1 + rows with a larger shown total');
      expect(s.rank(_idx(s, 'elchin. huseynov')), 2);
    });

    test('a red row is never approved directly: dialog A must ask', () {
      final s = _withRed();
      final step = s.approveCurrent();
      expect(step.needsAllowDialog, isTrue);
      expect(step.event, isNull);
      expect(step.session.kind(s.current!), ReviewKind.red);
      expect(s.approveGroup().needsAllowDialog, isTrue);
    });

    test('allowing the red row records both amounts and moves on', () {
      final s = _withRed();
      final g = s.current!;
      final step = s.allowCurrentRed();
      expect(step.session.kind(g), ReviewKind.allowedRed);
      expect(step.event!.code, ReviewEventCode.redAllowed);
      expect(step.event!.expectedMinor, 210000);
      expect(step.event!.shownMinor, 201000);
      expect(step.session.current, _idx(s, 'tural. guliyev'));
      expect(step.session.queue.first, g, reason: 'allowed rows stay');
      expect(step.session.unresolvedRedCount, 0);
    });

    test('Enter approves one orange row and goes to the next unresolved', () {
      final s = ReviewSession.start(_model());
      final step = s.approveCurrent();
      final tural = _idx(s, 'tural. guliyev');
      expect(step.session.kind(tural), ReviewKind.done);
      expect(step.event!.mode, ApprovalMode.individual);
      expect(step.session.current, _idx(s, 'chinare. babayeva'));
      expect(step.session.progressDone, 1);
    });

    test(
      'group approval takes every row of the reason; undo takes it back',
      () {
        final s = ReviewSession.start(
          _model(),
        ).select(_idx(ReviewSession.start(_model()), 'leyla. isgenderova'));
        final step = s.approveGroup();
        expect(step.event!.mode, ApprovalMode.group);
        expect(_names0(s, step.session.approved), _zeroOrder);
        expect(step.session.unresolved, [_idx(s, 'tural. guliyev')]);
        final undone = step.session.undo();
        expect(undone.session.approved, isEmpty);
        expect(undone.session.current, _idx(s, 'chinare. babayeva'));
        expect(undone.event!.code, ReviewEventCode.undone);
        expect(undone.event!.employeeIds, hasLength(6));
      },
    );

    test('"Hamısını təsdiqlə" never touches a red row', () {
      final s = _withRed();
      final step = s.approveAll();
      expect(step.session.unresolvedWarnCount, 0);
      expect(step.session.unresolvedRedCount, 1);
      expect(step.session.approved, isNot(contains(s.current)));
      expect(step.session.canFinish, isFalse);
    });

    test('undo reverses an allowance; revoke takes back the current one', () {
      final allowed = _withRed().allowCurrentRed().session;
      final g = _idx(allowed, 'gunel. gasimova');
      final undone = allowed.undo().session;
      expect(undone.kind(g), ReviewKind.red);
      expect(undone.current, g);

      final revoked = allowed.select(g).revokeCurrentAllowance();
      expect(revoked.session.kind(g), ReviewKind.red);
      expect(revoked.event!.code, ReviewEventCode.allowanceRevoked);
      expect(revoked.session.undoStack, isEmpty);
    });

    test('editing back to the computed total makes the row ok again', () {
      final s = _withRed().allowCurrentRed().session;
      final g = _idx(s, 'gunel. gasimova');
      final fixed = s.editShown(g, Money.fromMinorUnits(210000)).session;
      expect(fixed.kind(g), ReviewKind.ok);
      expect(fixed.queue, isNot(contains(g)));
      expect(fixed.allowedRed, isEmpty);
      expect(fixed.shownTotal, Money.fromMinorUnits(887050));
    });

    test('an edit drops the row\'s approval; a negative value is refused', () {
      final s = ReviewSession.start(_model()).approveCurrent().session;
      final tural = _idx(s, 'tural. guliyev');
      expect(s.kind(tural), ReviewKind.done);
      final edited = s.editShown(tural, Money.fromMinorUnits(100)).session;
      expect(edited.approved, isNot(contains(tural)));
      expect(edited.kind(tural), ReviewKind.red);
      final refused = s.editShown(tural, Money.fromMinorUnits(-1));
      expect(refused.event, isNull);
      expect(identical(refused.session, s), isTrue);
    });

    test('move walks the whole queue, clamped at both ends', () {
      final s = ReviewSession.start(_model());
      expect(s.move(-1).current, s.queue.first);
      var m = s;
      for (var i = 0; i < 20; i++) {
        m = m.move(1);
      }
      expect(m.current, s.queue.last);
      expect(m.position, s.queue.length);
    });

    test('finish needs nothing unresolved and records the allowed count', () {
      final s = _withRed();
      expect(s.finish().event, isNull);
      final ready = s.allowCurrentRed().session.approveAll().session;
      expect(ready.canFinish, isTrue);
      final done = ready.finish();
      expect(done.session.finished, isTrue);
      expect(done.event!.code, ReviewEventCode.finished);
      expect(done.event!.count, 1);
      expect(done.session.approveCurrent().event, isNull);
    });

    test('left anchor: first original row, or the list end without one', () {
      final s = ReviewSession.start(_model());
      expect(s.leftAnchor(_idx(s, 'nigar. aliyeva')), 0);
      expect(s.leftAnchor(_idx(s, 'tural. guliyev')), 5);
      expect(s.leftAnchor(_idx(s, 'chinare. babayeva')), 7);
    });
  });

  group('parseEditedTotal', () {
    test('accepts digits with one dot or comma and at most 2 decimals', () {
      expect(parseEditedTotal('2100'), Money.fromMinorUnits(210000));
      expect(parseEditedTotal('2100.5'), Money.fromMinorUnits(210050));
      expect(parseEditedTotal(' 2100,05 '), Money.fromMinorUnits(210005));
      expect(parseEditedTotal('0'), Money.zero);
    });

    test('refuses everything else', () {
      for (final bad in [
        '',
        '-1',
        '1.234',
        '1.2.3',
        '1,000.00',
        'abc',
        '1e3',
        '12.',
        '+5',
        '10000000000.01',
      ]) {
        expect(parseEditedTotal(bad), isNull, reason: bad);
      }
      expect(parseEditedTotal('10000000000'), isNotNull);
    });
  });

  group('Tarixçə counts (S29)', () {
    test('a fresh review: orange rows counted, nothing fixed', () {
      final s = ReviewSession.start(_model());
      final orange = [
        for (var i = 0; i < s.model.right.length; i++)
          if (s.model.right[i].reason != null) i,
      ];
      expect(orange, isNotEmpty);
      expect(s.warnRowCount, orange.length);
      expect(
        s.approveAll().session.warnRowCount,
        orange.length,
        reason: 'approving keeps the row orange in history',
      );
      expect(s.fixedRedCount, 0);
    });

    test('a red row set back to the computed total counts as fixed; a red '
        'row still red does not', () {
      final red = _withRed();
      final g = _idx(red, 'gunel. gasimova');
      expect(red.fixedRedCount, 0);
      final fixed = red.editShown(g, red.model.right[g].expected).session;
      expect(fixed.fixedRedCount, 1);
      expect(fixed.select(g).fixedRedCount, 1);
    });

    test('an amount read back from Excel and then corrected counts as '
        'fixed', () {
      final start = ReviewSession.start(_model());
      final tural = _idx(start, 'tural. guliyev');
      final id = start.model.right[tural].employeeId;
      final red = start.applyFileTotals({id: Money.fromMinorUnits(100)});
      expect(red.session.fixedRedCount, 0);
      final back = red.session.applyFileTotals({
        id: start.model.right[tural].expected,
      });
      expect(back.session.fixedRedCount, 1);
    });

    test('an orange row made red no longer counts as orange', () {
      final s = ReviewSession.start(_model());
      final i = [
        for (var k = 0; k < s.model.right.length; k++)
          if (s.model.right[k].reason != null) k,
      ].first;
      final before = s.warnRowCount;
      final red = s.editShown(i, Money.fromMinorUnits(12345)).session;
      expect(red.warnRowCount, before - 1);
    });
  });

  group('applyFileTotals (A-024: amounts changed in Excel)', () {
    test('changed amounts become red rows, unchanged rows keep their '
        'approvals, and one event lists the changed employees', () {
      final start = ReviewSession.start(_model()).approveAll().session;
      final g = _idx(start, 'gunel. gasimova');
      final tural = _idx(start, 'tural. guliyev');
      final chinare = _idx(start, 'chinare. babayeva');
      expect(start.approved, containsAll([tural, chinare]));
      final step = start.applyFileTotals({
        for (final r in start.model.right) r.employeeId: r.expected,
        start.model.right[g].employeeId: Money.fromMinorUnits(201000),
        start.model.right[tural].employeeId: Money.fromMinorUnits(100),
      });
      final s = step.session;
      expect(s.kind(g), ReviewKind.red);
      expect(s.kind(tural), ReviewKind.red);
      expect(s.approved, isNot(contains(tural)));
      expect(s.approved, contains(chinare));
      expect(s.current, s.queue.first);
      expect(s.unresolvedRedCount, 2);
      expect(step.event!.code, ReviewEventCode.fileReread);
      expect(step.event!.employeeIds.toSet(), {
        start.model.right[g].employeeId,
        start.model.right[tural].employeeId,
      });
      expect(step.event!.count, 2);
      expect(step.event!.shownMinor, isNull, reason: 'no amounts logged');
    });

    test('an amount set back to the computed total clears an F2 edit and '
        'its allowance', () {
      final s = _withRed().allowCurrentRed().session;
      final g = _idx(s, 'gunel. gasimova');
      final step = s.applyFileTotals({
        s.model.right[g].employeeId: s.model.right[g].expected,
      });
      expect(step.session.kind(g), ReviewKind.ok);
      expect(step.session.allowedRed, isEmpty);
    });

    test('nothing changed, unknown IDs and negative amounts change '
        'nothing', () {
      final s = ReviewSession.start(_model());
      final same = s.applyFileTotals({
        for (final r in s.model.right) r.employeeId: r.expected,
        'nobody': Money.fromMinorUnits(5),
        s.model.right.first.employeeId: Money.fromMinorUnits(-1),
      });
      expect(same.event, isNull);
      expect(identical(same.session, s), isTrue);
    });

    test('a finished review is never changed', () {
      final s = ReviewSession.start(_model()).approveAll().session;
      final done = s.finish().session;
      final step = done.applyFileTotals({
        s.model.right.first.employeeId: Money.fromMinorUnits(1),
      });
      expect(step.event, isNull);
    });
  });
}
