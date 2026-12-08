import 'package:finsoft_rating/application/history/history_listing.dart';
import 'package:finsoft_rating/application/ports/run_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';

RunReviewSummary _review({
  int warn = 0,
  int fixed = 0,
  int allowed = 0,
  int decisions = 0,
  int shown = 100000,
}) => RunReviewSummary(
  warnCount: warn,
  fixedRedCount: fixed,
  allowedRedCount: allowed,
  decisionCount: decisions,
  shownTotalMinor: shown,
);

StoredRun _run(
  String id,
  String date, {
  int version = 1,
  RunStatus status = RunStatus.finalized,
  int finalizedHour = 9,
  RunReviewSummary? review,
  bool finalized = true,
}) => StoredRun(
  id: id,
  runDate: LocalDate.tryParse(date)!,
  versionNo: version,
  status: status,
  sourceSha256: 'a' * 64,
  parserProfileId: 'p',
  grandTotalMinor: 100000,
  rowsRead: 3,
  rowsApproved: 3,
  createdAt: DateTime.utc(2026, 12, 1),
  outputPath:
      'C:\\Mock\\Reytinq\\Reytinq_$date${version > 1 ? '_v$version' : ''}.xlsx',
  finalizedAt: finalized ? DateTime.utc(2026, 12, 1, finalizedHour) : null,
  review: review,
);

void main() {
  test('only final runs, the most recently finalized first, then newer '
      'date and higher version', () {
    final listing = HistoryListing.of([
      _run('old', '2026-11-02', finalizedHour: 8, review: _review()),
      _run('draft', '2026-11-30', status: RunStatus.draft, finalized: false),
      _run('q', '2026-11-29', status: RunStatus.quarantined, finalized: false),
      // Finished last although its date is older: it comes first.
      _run('late', '2026-10-15', finalizedHour: 12, review: _review()),
      _run('v1', '2026-11-03', finalizedHour: 10, review: _review()),
      _run('v2', '2026-11-03', version: 2, finalizedHour: 10),
      _run('legacy', '2026-11-20', finalized: false),
    ]);
    expect(listing.rows.map((r) => r.run.id), [
      'late',
      'v2',
      'v1',
      'old',
      'legacy',
    ]);
  });

  test('status: allowed red first, then correction, then notes', () {
    HistoryStatus of(StoredRun r) => HistoryListing.statusOf(r);
    expect(
      of(_run('a', '2026-11-01', review: _review())),
      HistoryStatus.approved,
    );
    expect(of(_run('b', '2026-11-01')), HistoryStatus.approved);
    expect(
      of(_run('c', '2026-11-01', review: _review(warn: 1))),
      HistoryStatus.withNotes,
    );
    expect(
      of(_run('d', '2026-11-01', review: _review(fixed: 1))),
      HistoryStatus.withNotes,
    );
    expect(
      of(_run('e', '2026-11-01', review: _review(decisions: 1))),
      HistoryStatus.withNotes,
    );
    expect(
      of(_run('f', '2026-11-01', version: 2, review: _review(warn: 3))),
      HistoryStatus.correction,
    );
    expect(
      of(_run('g', '2026-11-01', version: 2, review: _review(allowed: 1))),
      HistoryStatus.allowedRed,
    );
  });

  test('file name has no folder; shown total falls back to the grand '
      'total', () {
    final listing = HistoryListing.of([
      _run('a', '2026-11-01', review: _review(allowed: 1, shown: 7)),
      _run('b', '2026-11-02', finalizedHour: 10),
    ]);
    final a = listing.rows.firstWhere((r) => r.run.id == 'a');
    final b = listing.rows.firstWhere((r) => r.run.id == 'b');
    expect(a.fileName, 'Reytinq_2026-11-01.xlsx');
    expect(a.shownTotalMinor, 7);
    expect(b.shownTotalMinor, 100000);
    expect(b.differenceCount, 0);
  });

  group('filters', () {
    final listing = HistoryListing.of([
      _run('plain', '2026-11-01', finalizedHour: 1, review: _review()),
      _run('warn', '2026-11-02', finalizedHour: 2, review: _review(warn: 2)),
      _run('fixed', '2026-11-03', finalizedHour: 3, review: _review(fixed: 1)),
      _run(
        'allowed',
        '2026-12-01',
        finalizedHour: 4,
        review: _review(allowed: 1),
      ),
      _run(
        'decided',
        '2026-12-02',
        finalizedHour: 5,
        review: _review(decisions: 1),
      ),
      _run('v2', '2026-12-02', version: 2, finalizedHour: 6, review: _review()),
    ]);
    List<String> ids(HistoryFilter f) => [
      for (final r in listing.filter(f)) r.run.id,
    ];

    test('none: every row', () {
      expect(ids(const HistoryFilter()), hasLength(6));
    });

    test('date is a contains-match on the ISO date', () {
      expect(ids(const HistoryFilter(date: ' 2026-11 ')), [
        'fixed',
        'warn',
        'plain',
      ]);
      expect(ids(const HistoryFilter(date: '12-02')), ['v2', 'decided']);
      expect(ids(const HistoryFilter(date: '2025')), isEmpty);
    });

    test('status', () {
      expect(ids(const HistoryFilter(status: HistoryStatus.approved)), [
        'plain',
      ]);
      expect(ids(const HistoryFilter(status: HistoryStatus.withNotes)), [
        'decided',
        'fixed',
        'warn',
      ]);
      expect(ids(const HistoryFilter(status: HistoryStatus.allowedRed)), [
        'allowed',
      ]);
      expect(ids(const HistoryFilter(status: HistoryStatus.correction)), [
        'v2',
      ]);
    });

    test('only differences: ⚠ + ✕ fixed + ✕ allowed > 0 (decisions do '
        'not count)', () {
      expect(ids(const HistoryFilter(onlyDifferences: true)), [
        'allowed',
        'fixed',
        'warn',
      ]);
    });

    test('only allowed red, and filters combine', () {
      expect(ids(const HistoryFilter(onlyAllowedRed: true)), ['allowed']);
      expect(ids(const HistoryFilter(onlyDifferences: true, date: '2026-11')), [
        'fixed',
        'warn',
      ]);
      expect(
        ids(
          const HistoryFilter(
            onlyAllowedRed: true,
            status: HistoryStatus.approved,
          ),
        ),
        isEmpty,
      );
    });
  });
}
