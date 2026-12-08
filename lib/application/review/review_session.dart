import 'package:rating_core/rating_core.dart';

/// How a final-file row looks in the review (DESIGN.md Step 5, rule 2).
enum ReviewKind {
  /// Shown total equals the computed total and nothing to confirm.
  ok,

  /// Has a reason to confirm and is not yet approved (orange).
  warn,

  /// Shown total differs from the computed total (red).
  red,

  /// A red row the user allowed through dialog A (A-023).
  allowedRed,

  /// A warn row the user approved (grey).
  done,
}

/// Why a row is orange (DESIGN.md Step 4 reasons).
enum ReviewReason {
  /// An employee with no approved sales on the day ("Satış yoxdur").
  noSales,

  /// An employee whose only rows carry another date ("Digər tarix").
  otherDate,
}

/// How an approval was given, for the audit log.
enum ApprovalMode {
  /// Enter or "Təsdiqlə" on one row.
  individual,

  /// Ctrl+Enter: every pending row with the same reason.
  group,

  /// "Hamısını təsdiqlə": every pending orange row.
  all,
}

/// One original data row, in file order (the left pane).
final class ReviewLeftRow {
  /// Creates a [ReviewLeftRow].
  const ReviewLeftRow(this.row);

  /// The row as read from the file.
  final RawSaleRow row;
}

/// One final-file row (the right pane): a ranked employee.
final class ReviewRightRow {
  /// Creates a [ReviewRightRow].
  const ReviewRightRow({
    required this.employeeId,
    required this.displayName,
    required this.expected,
    required this.leftRows,
    required this.reason,
  });

  /// Roster ID.
  final String employeeId;

  /// Roster spelling (exported).
  final String displayName;

  /// Total computed by the core.
  final Money expected;

  /// Left-pane indexes of this row's original rows, ascending.
  final List<int> leftRows;

  /// Orange reason, or `null`.
  final ReviewReason? reason;
}

/// The fixed part of a review: both panes, built once from a checked day.
final class ReviewModel {
  /// Creates a [ReviewModel].
  ReviewModel({
    required List<ReviewLeftRow> left,
    required List<ReviewRightRow> right,
  }) : left = List.unmodifiable(left),
       right = List.unmodifiable(right);

  /// Builds the panes. [approvedRowsByEmployee] holds the file row numbers
  /// the core summed for each employee. An employee without approved rows
  /// is linked to rows of another date by the core's exact match rules
  /// (external ID, else `buildNameKey`), for display only.
  factory ReviewModel.build({
    required List<RawSaleRow> dataRows,
    required List<RankedEmployeeRow> rankedRows,
    required Map<String, List<int>> approvedRowsByEmployee,
    required RosterSnapshot roster,
    required LocalDate runDate,
  }) {
    final leftIndexOf = <int, int>{
      for (var i = 0; i < dataRows.length; i++) dataRows[i].rowIndex: i,
    };
    final byId = {for (final e in roster.employees) e.id: e};
    List<int> otherDateRows(Employee employee) {
      final key = buildNameKey(employee.fullName);
      return [
        for (var i = 0; i < dataRows.length; i++)
          if (dataRows[i].date case final d? when d != runDate)
            if (_sameEmployee(dataRows[i], employee, key)) i,
      ];
    }

    final right = <ReviewRightRow>[];
    for (final ranked in rankedRows) {
      final approved = [
        for (final rowIndex in approvedRowsByEmployee[ranked.employeeId] ?? [])
          ?leftIndexOf[rowIndex],
      ]..sort();
      var leftRows = approved;
      ReviewReason? reason;
      if (ranked.approvedRowCount == 0) {
        final employee = byId[ranked.employeeId];
        final other = employee == null
            ? const <int>[]
            : otherDateRows(employee);
        leftRows = other;
        reason = other.isEmpty ? ReviewReason.noSales : ReviewReason.otherDate;
      }
      right.add(
        ReviewRightRow(
          employeeId: ranked.employeeId,
          displayName: ranked.displayName,
          expected: ranked.total,
          leftRows: leftRows,
          reason: reason,
        ),
      );
    }
    return ReviewModel(
      left: [for (final r in dataRows) ReviewLeftRow(r)],
      right: right,
    );
  }

  /// Original data rows.
  final List<ReviewLeftRow> left;

  /// Final-file rows in ranking order.
  final List<ReviewRightRow> right;

  /// Sum of the computed totals (left footer).
  Money get expectedTotal =>
      right.fold(Money.zero, (sum, row) => sum + row.expected);

  static bool _sameEmployee(RawSaleRow row, Employee employee, String key) {
    final externalId = row.employeeExternalId?.trim();
    if (externalId != null && externalId.isNotEmpty) {
      return externalId == employee.externalId;
    }
    final name = row.employeeName;
    return name != null && buildNameKey(name) == key;
  }
}

/// One undoable step.
sealed class ReviewAction {
  const ReviewAction(this.rows);

  /// Rows the step touched; the first one becomes current on undo.
  final List<int> rows;
}

/// Rows approved together.
final class ApprovalAction extends ReviewAction {
  /// Creates an [ApprovalAction].
  const ApprovalAction(super.rows, this.mode);

  /// How they were approved.
  final ApprovalMode mode;
}

/// A red row allowed through dialog A.
final class AllowRedAction extends ReviewAction {
  /// Creates an [AllowRedAction] for [row].
  AllowRedAction(int row) : super([row]);
}

/// What happened, for the audit log (codes and IDs; amounts only for an
/// allowed red row, A-023).
enum ReviewEventCode {
  /// Orange rows approved.
  approved,

  /// A red row allowed.
  redAllowed,

  /// An allowance taken back ("İcazəni ləğv et").
  allowanceRevoked,

  /// A final-file total changed (F2).
  cellEdited,

  /// Amounts read back from the draft file the user edited in Excel.
  fileReread,

  /// The last approval or allowance undone.
  undone,

  /// The review was finished ("Bitir").
  finished,
}

/// One audit-worthy review step.
final class ReviewEvent {
  /// Creates a [ReviewEvent].
  const ReviewEvent(
    this.code, {
    this.employeeIds = const [],
    this.mode,
    this.expectedMinor,
    this.shownMinor,
    this.count,
  });

  /// What happened.
  final ReviewEventCode code;

  /// Employees concerned.
  final List<String> employeeIds;

  /// Approval mode, for [ReviewEventCode.approved] and undo of one.
  final ApprovalMode? mode;

  /// Computed total (allowed red only).
  final int? expectedMinor;

  /// Shown total (allowed red only).
  final int? shownMinor;

  /// A count (finish: allowed red rows).
  final int? count;
}

/// The result of a review step: the new session, the event to audit, and
/// whether dialog A must open (a red row is never allowed directly).
final class ReviewStep {
  /// Creates a [ReviewStep].
  const ReviewStep(this.session, {this.event, this.needsAllowDialog = false});

  /// Session after the step.
  final ReviewSession session;

  /// Event to audit, or `null` when nothing changed.
  final ReviewEvent? event;

  /// Dialog A must ask before the current red row is allowed.
  final bool needsAllowDialog;
}

/// The review of one checked day (DESIGN.md Step 5 rules), immutable: every
/// action returns a new session. Pure Dart, no clock, no IO.
final class ReviewSession {
  ReviewSession._({
    required this.model,
    required Map<int, Money> shown,
    required Set<int> approved,
    required Set<int> allowedRed,
    required this.current,
    required List<ReviewAction> undoStack,
    required this.initialQueueLength,
    required this.finished,
    Set<int> everRed = const {},
  }) : _everRed = Set.unmodifiable(everRed),
       _shown = Map.unmodifiable(shown),
       approved = Set.unmodifiable(approved),
       allowedRed = Set.unmodifiable(allowedRed),
       undoStack = List.unmodifiable(undoStack);

  /// Starts a review: every shown total equals the computed one, nothing
  /// approved, current = the first queue row.
  factory ReviewSession.start(ReviewModel model) {
    final s = ReviewSession._(
      model: model,
      shown: const {},
      approved: const {},
      allowedRed: const {},
      current: null,
      undoStack: const [],
      initialQueueLength: 0,
      finished: false,
    );
    final queue = s.queue;
    return s._copy(
      current: queue.isEmpty ? null : queue.first,
      initialQueueLength: queue.length,
    );
  }

  /// Both panes.
  final ReviewModel model;
  final Map<int, Money> _shown;

  /// Approved orange rows.
  final Set<int> approved;

  /// Allowed red rows.
  final Set<int> allowedRed;

  /// Current row (right-pane index), `null` when the queue was empty.
  final int? current;

  /// Undoable approvals and allowances, oldest first.
  final List<ReviewAction> undoStack;

  /// Queue length at the start ("T0").
  final int initialQueueLength;

  /// Whether "Bitir" was confirmed.
  final bool finished;

  /// Rows that were red at some point (typed or read from the edited file).
  final Set<int> _everRed;

  /// Rows that were red and now show the computed total again
  /// ("✕ Düzəldilib" in Tarixçə).
  int get fixedRedCount => _everRed.where((i) => !isRed(i)).length;

  /// Orange rows: rows with a reason that show the computed total.
  int get warnRowCount => [
    for (var i = 0; i < model.right.length; i++)
      if (!isRed(i) && model.right[i].reason != null) i,
  ].length;

  /// Total shown in the final file for row [i].
  Money shown(int i) => _shown[i] ?? model.right[i].expected;

  /// Sum of the shown totals (right footer).
  Money get shownTotal {
    var sum = Money.zero;
    for (var i = 0; i < model.right.length; i++) {
      sum += shown(i);
    }
    return sum;
  }

  /// Whether row [i]'s shown total differs from the computed one. Money is
  /// exact, so any difference counts.
  bool isRed(int i) => shown(i) != model.right[i].expected;

  /// Rule 2.
  ReviewKind kind(int i) {
    if (isRed(i)) {
      return allowedRed.contains(i) ? ReviewKind.allowedRed : ReviewKind.red;
    }
    if (model.right[i].reason != null) {
      return approved.contains(i) ? ReviewKind.done : ReviewKind.warn;
    }
    return ReviewKind.ok;
  }

  /// Rule 6: 1 + rows with a larger shown total.
  int rank(int i) {
    final mine = shown(i);
    var larger = 0;
    for (var j = 0; j < model.right.length; j++) {
      if (shown(j) > mine) larger++;
    }
    return larger + 1;
  }

  /// Rule 3: red rows in file order, then orange rows with original rows
  /// by their first one, then orange rows without, in file order.
  List<int> get queue {
    final red = <int>[];
    final withLeft = <int>[];
    final withoutLeft = <int>[];
    for (var i = 0; i < model.right.length; i++) {
      switch (kind(i)) {
        case ReviewKind.red || ReviewKind.allowedRed:
          red.add(i);
        case ReviewKind.warn || ReviewKind.done:
          (model.right[i].leftRows.isEmpty ? withoutLeft : withLeft).add(i);
        case ReviewKind.ok:
          break;
      }
    }
    withLeft.sort(
      (a, b) => model.right[a].leftRows.first.compareTo(
        model.right[b].leftRows.first,
      ),
    );
    return [...red, ...withLeft, ...withoutLeft];
  }

  /// Rule 4: queue rows still red or orange.
  List<int> get unresolved => [
    for (final i in queue)
      if (kind(i) == ReviewKind.red || kind(i) == ReviewKind.warn) i,
  ];

  /// Unresolved red rows.
  int get unresolvedRedCount =>
      unresolved.where((i) => kind(i) == ReviewKind.red).length;

  /// Unresolved orange rows.
  int get unresolvedWarnCount =>
      unresolved.where((i) => kind(i) == ReviewKind.warn).length;

  /// Rule 5.
  int get progressDone {
    final done = initialQueueLength - unresolved.length;
    return done < 0 ? 0 : done;
  }

  /// Rule 16: "Bitir" is possible only with nothing unresolved.
  bool get canFinish => unresolved.isEmpty;

  /// 1-based position of the current row in the queue, or 0.
  int get position {
    final c = current;
    return c == null ? 0 : queue.indexOf(c) + 1;
  }

  /// Rule 8.
  ReviewStep approveCurrent() {
    final c = current;
    if (c == null || finished) return ReviewStep(this);
    switch (kind(c)) {
      case ReviewKind.warn:
        return _approve([c], ApprovalMode.individual);
      case ReviewKind.red:
        return ReviewStep(this, needsAllowDialog: true);
      case _:
        return ReviewStep(_copy(current: _nextUnresolved(c)));
    }
  }

  /// Rule 9: a red current row works like [approveCurrent]; otherwise every
  /// orange row with the current row's reason is approved.
  ReviewStep approveGroup() {
    final c = current;
    if (c == null || finished) return ReviewStep(this);
    final k = kind(c);
    if (k == ReviewKind.red) return approveCurrent();
    if (k != ReviewKind.warn && k != ReviewKind.done) return ReviewStep(this);
    final reason = model.right[c].reason;
    final rows = [
      for (final i in queue)
        if (kind(i) == ReviewKind.warn && model.right[i].reason == reason) i,
    ];
    return _approve(rows, ApprovalMode.group);
  }

  /// Pending orange rows ("Hamısını təsdiqlə" count).
  int get pendingWarnCount => unresolvedWarnCount;

  /// Rule 10: every orange row; red rows are never touched.
  ReviewStep approveAll() {
    if (finished) return ReviewStep(this);
    final rows = [
      for (final i in queue)
        if (kind(i) == ReviewKind.warn) i,
    ];
    return _approve(rows, ApprovalMode.all);
  }

  /// Rule 11: allows the current red row (only after dialog A).
  ReviewStep allowCurrentRed() {
    final c = current;
    if (c == null || finished || kind(c) != ReviewKind.red) {
      return ReviewStep(this);
    }
    final next = _copy(
      allowedRed: {...allowedRed, c},
      undoStack: [...undoStack, AllowRedAction(c)],
    );
    return ReviewStep(
      next._copy(current: next._nextUnresolved(c)),
      event: ReviewEvent(
        ReviewEventCode.redAllowed,
        employeeIds: [model.right[c].employeeId],
        expectedMinor: model.right[c].expected.minorUnits,
        shownMinor: shown(c).minorUnits,
      ),
    );
  }

  /// "İcazəni ləğv et": takes back the current row's allowance.
  ReviewStep revokeCurrentAllowance() {
    final c = current;
    if (c == null || finished || kind(c) != ReviewKind.allowedRed) {
      return ReviewStep(this);
    }
    return ReviewStep(
      _copy(
        allowedRed: {...allowedRed}..remove(c),
        undoStack: [
          for (final a in undoStack)
            if (!(a is AllowRedAction && a.rows.first == c)) a,
        ],
      ),
      event: ReviewEvent(
        ReviewEventCode.allowanceRevoked,
        employeeIds: [model.right[c].employeeId],
      ),
    );
  }

  /// Rule 12: sets row [i]'s shown total and drops its approval and
  /// allowance. A negative value is refused (no change).
  ReviewStep editShown(int i, Money value) {
    if (finished || i < 0 || i >= model.right.length || value.isNegative) {
      return ReviewStep(this);
    }
    if (value == shown(i)) return ReviewStep(this);
    final shownNext = {..._shown};
    if (value == model.right[i].expected) {
      shownNext.remove(i);
    } else {
      shownNext[i] = value;
    }
    return ReviewStep(
      _copy(
        shown: shownNext,
        approved: {...approved}..remove(i),
        allowedRed: {...allowedRed}..remove(i),
      ),
      event: ReviewEvent(
        ReviewEventCode.cellEdited,
        employeeIds: [model.right[i].employeeId],
      ),
    );
  }

  /// A-024: takes the amounts of the draft file the user edited in Excel
  /// ([totals] by employee ID). Every row whose amount differs from what
  /// is shown now is changed as by [editShown] (its approval and allowance
  /// are dropped); other rows keep theirs. Unknown IDs and negative amounts
  /// are ignored. The current row moves to the first queue row.
  ReviewStep applyFileTotals(Map<String, Money> totals) {
    if (finished) return ReviewStep(this);
    final shownNext = {..._shown};
    final approvedNext = {...approved};
    final allowedNext = {...allowedRed};
    final changed = <String>[];
    for (var i = 0; i < model.right.length; i++) {
      final row = model.right[i];
      final value = totals[row.employeeId];
      if (value == null || value.isNegative || value == shown(i)) continue;
      if (value == row.expected) {
        shownNext.remove(i);
      } else {
        shownNext[i] = value;
      }
      approvedNext.remove(i);
      allowedNext.remove(i);
      changed.add(row.employeeId);
    }
    if (changed.isEmpty) return ReviewStep(this);
    final next = _copy(
      shown: shownNext,
      approved: approvedNext,
      allowedRed: allowedNext,
    );
    final queue = next.queue;
    return ReviewStep(
      next._copy(current: queue.isEmpty ? current : queue.first),
      event: ReviewEvent(
        ReviewEventCode.fileReread,
        employeeIds: changed,
        count: changed.length,
      ),
    );
  }

  /// Rule 13: reverses the last approval or allowance.
  ReviewStep undo() {
    if (undoStack.isEmpty || finished) return ReviewStep(this);
    final last = undoStack.last;
    final stack = [...undoStack]..removeLast();
    final next = switch (last) {
      ApprovalAction() => _copy(
        approved: {...approved}..removeAll(last.rows),
        undoStack: stack,
        current: last.rows.first,
      ),
      AllowRedAction() => _copy(
        allowedRed: {...allowedRed}..removeAll(last.rows),
        undoStack: stack,
        current: last.rows.first,
      ),
    };
    return ReviewStep(
      next,
      event: ReviewEvent(
        ReviewEventCode.undone,
        employeeIds: [for (final i in last.rows) model.right[i].employeeId],
        mode: last is ApprovalAction ? last.mode : null,
      ),
    );
  }

  /// Rule 15: walks the whole queue, clamped at both ends. A current row
  /// outside the queue (made ok by an edit) moves to the queue's first
  /// (down) or last (up) row.
  ReviewSession move(int delta) {
    final q = queue;
    if (q.isEmpty) return this;
    final at = current == null ? -1 : q.indexOf(current!);
    if (at < 0) return _copy(current: delta > 0 ? q.first : q.last);
    final target = (at + delta).clamp(0, q.length - 1);
    return _copy(current: q[target]);
  }

  /// Makes [i] current (a click on a row).
  ReviewSession select(int i) =>
      i < 0 || i >= model.right.length ? this : _copy(current: i);

  /// Rule 16: marks the review finished when nothing is unresolved.
  ReviewStep finish() {
    if (!canFinish || finished) return ReviewStep(this);
    return ReviewStep(
      _copy(finished: true),
      event: ReviewEvent(ReviewEventCode.finished, count: allowedRed.length),
    );
  }

  /// Left-pane index the current row aligns to: its first original row,
  /// or the list end when it has none.
  int leftAnchor(int i) {
    final rows = model.right[i].leftRows;
    return rows.isEmpty ? model.left.length : rows.first;
  }

  ReviewStep _approve(List<int> rows, ApprovalMode mode) {
    if (rows.isEmpty) return ReviewStep(this);
    final next = _copy(
      approved: {...approved, ...rows},
      undoStack: [...undoStack, ApprovalAction(rows, mode)],
    );
    final from = current ?? rows.first;
    return ReviewStep(
      next._copy(current: next._nextUnresolved(from)),
      event: ReviewEvent(
        ReviewEventCode.approved,
        employeeIds: [for (final i in rows) model.right[i].employeeId],
        mode: mode,
      ),
    );
  }

  /// Rule 14: the next unresolved row after [from] in queue order,
  /// wrapping; [from] stays when none is unresolved.
  int? _nextUnresolved(int from) {
    final q = queue;
    final open = unresolved.toSet();
    if (open.isEmpty) return from;
    final at = q.indexOf(from);
    for (var step = 1; step <= q.length; step++) {
      final i = q[(at + step) % q.length];
      if (open.contains(i)) return i;
    }
    return from;
  }

  ReviewSession _copy({
    Map<int, Money>? shown,
    Set<int>? approved,
    Set<int>? allowedRed,
    int? current,
    List<ReviewAction>? undoStack,
    int? initialQueueLength,
    bool? finished,
  }) => ReviewSession._(
    model: model,
    shown: shown ?? _shown,
    approved: approved ?? this.approved,
    allowedRed: allowedRed ?? this.allowedRed,
    current: current ?? this.current,
    undoStack: undoStack ?? this.undoStack,
    initialQueueLength: initialQueueLength ?? this.initialQueueLength,
    finished: finished ?? this.finished,
    everRed: shown == null
        ? _everRed
        : {
            ..._everRed,
            for (final e in shown.entries)
              if (e.value != model.right[e.key].expected) e.key,
          },
  );
}

/// Parses a typed final-file total (DESIGN.md Step 9 "Editing"): digits,
/// one dot or comma, at most 2 decimals, value ≥ 0. Anything else (or a
/// value over the core parse limit) gives `null`, which cancels the edit.
/// Pure integer work, no `double`.
Money? parseEditedTotal(String text) {
  final match = RegExp(r'^(\d+)(?:[.,](\d{1,2}))?$').firstMatch(text.trim());
  if (match == null) return null;
  final whole = match.group(1)!;
  final fraction = (match.group(2) ?? '').padRight(2, '0');
  if (whole.length > 13) return null;
  final minor = int.parse(whole) * 100 + int.parse(fraction);
  if (minor > Money.maxParsedMinorUnits) return null;
  return Money.fromMinorUnits(minor);
}
