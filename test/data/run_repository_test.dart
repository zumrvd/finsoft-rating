import 'package:finsoft_rating/application/ports/actor.dart';
import 'package:finsoft_rating/application/ports/app_failure.dart';
import 'package:finsoft_rating/application/ports/clock.dart';
import 'package:finsoft_rating/application/ports/run_repository.dart';
import 'package:finsoft_rating/data/audit/audit_log_service.dart';
import 'package:finsoft_rating/data/db/app_database.dart';
import 'package:finsoft_rating/data/repositories/drift_profile_repository.dart';
import 'package:finsoft_rating/data/repositories/drift_roster_repository.dart';
import 'package:finsoft_rating/data/repositories/drift_run_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';
import 'package:sqlite3/sqlite3.dart';

final class _FakeClock implements Clock {
  _FakeClock(this._now);

  DateTime _now;

  @override
  DateTime nowUtc() {
    final current = _now;
    _now = _now.add(const Duration(seconds: 1));
    return current;
  }
}

// All names, hashes and amounts below are mock data.
const _nameA = 'test. bir';
const _nameB = 'test. iki';
const _totalA = 777123; // 7 771,23
const _totalB = 345601; // 3 456,01
final _sourceHash = 'a' * 64;
final _otherHash = 'b' * 64;
final _outputHash = 'c' * 64;
final _date = LocalDate(2026, 12, 4);

final class _Fixture {
  _Fixture(
    this.db,
    this.audit,
    this.runs,
    this.profileId,
    this.empA,
    this.empB,
  );

  final AppDatabase db;
  final AuditLogService audit;
  final DriftRunRepository runs;
  final String profileId;
  final String empA;
  final String empB;
}

const _actor = Actor(id: 'op-1', role: 'operator');

Future<_Fixture> _build() async {
  final clock = _FakeClock(DateTime.utc(2026, 12, 6, 9));
  var seq = 0;
  String nextId() => 'id-${++seq}';
  final db = AppDatabase.inMemory(nowUtc: clock.nowUtc);
  final audit = AuditLogService(db, nowUtc: clock.nowUtc, nextId: nextId);
  final roster = DriftRosterRepository(db, audit, clock, nextId: nextId);
  final profiles = DriftProfileRepository(db, audit, clock, nextId: nextId);
  final runs = DriftRunRepository(db, audit, clock, nextId: nextId);

  final a = await roster.createEmployee(fullName: _nameA, actor: _actor);
  final b = await roster.createEmployee(fullName: _nameB, actor: _actor);
  final profile = await profiles.ensureDefaultProfileExists(_actor);
  return _Fixture(db, audit, runs, _ok(profile).id, _ok(a).id, _ok(b).id);
}

RankingResult _ranking(
  _Fixture f, {
  LocalDate? date,
  bool exportable = true,
  List<ValidationIssue>? issues,
}) {
  final total = Money.fromMinorUnits(_totalA + _totalB);
  return RankingResult(
    runDate: date ?? _date,
    rankedRows: [
      RankedEmployeeRow(
        rank: 1,
        employeeId: f.empA,
        displayName: _nameA,
        total: Money.fromMinorUnits(_totalA),
        approvedRowCount: 2,
        isActive: true,
      ),
      RankedEmployeeRow(
        rank: 2,
        employeeId: f.empB,
        displayName: _nameB,
        total: Money.fromMinorUnits(_totalB),
        approvedRowCount: 1,
        isActive: true,
      ),
    ],
    issues:
        issues ??
        [
          ValidationIssue(
            id: 'zeroAmount:row:4',
            code: ValidationIssueCode.zeroAmount,
            severity: IssueSeverity.needsConfirmation,
            location: CellLocation(sheet: 'Sheet1', row: 4, column: 'B'),
            params: const {'sheet': 'Sheet1', 'row': '4'},
            rowIndex: 4,
            isResolved: true,
          ),
          ValidationIssue(
            id: 'excludedByStatus:global',
            code: ValidationIssueCode.excludedByStatus,
            severity: IssueSeverity.info,
            params: const {'count': '1'},
          ),
        ],
    reconciliation: ReconciliationReport(
      rowAccounting: const RowAccounting(
        rowsRead: 5,
        approvedCount: 4,
        excludedStatusCount: 1,
        excludedDateCount: 0,
        blankCount: 0,
        rejectedCount: 0,
        userExcludedCount: 0,
        totalRowCount: 0,
      ),
      moneyAccounting: MoneyAccounting(
        approvedInputSum: total,
        rankingTotalSum: total,
        userExcludedSum: Money.fromMinorUnits(0),
      ),
      dualPathMatched: exportable,
      invariantsPassed: true,
    ),
  );
}

final _resolutions = [
  IssueResolution(
    issueId: 'zeroAmount:row:4',
    confirmed: true,
    reason: 'Sınaq səbəbi',
  ),
];

T _ok<T>(Result<T, AppFailure> r) => switch (r) {
  Ok(:final value) => value,
  Err(:final error) => throw StateError('expected Ok, got $error'),
};

Matcher _fails(RunFailureCode code) => isA<Err<Object?, AppFailure>>().having(
  (e) => (e.error as RunFailure).code,
  'code',
  code,
);

Future<StoredRun> _draft(
  _Fixture f, {
  int versionNo = 1,
  String? hash,
  String? reason,
  String? supersedes,
}) async => _ok(
  await f.runs.createOrReplaceDraftRun(
    runDate: _date,
    versionNo: versionNo,
    sourceSha256: hash ?? _sourceHash,
    parserProfileId: f.profileId,
    issues: const [],
    correctionReason: reason,
    supersedesRunId: supersedes,
    actor: _actor,
  ),
);

Future<Result<StoredRun, AppFailure>> _finalize(
  _Fixture f,
  StoredRun draft, {
  RankingResult? ranking,
  String? hash,
  int? versionNo,
  List<IssueResolution>? resolutions,
  RunReviewSummary? review,
}) => f.runs.finalizeRun(
  draftRunId: draft.id,
  ranking: ranking ?? _ranking(f),
  sourceSha256: hash ?? draft.sourceSha256,
  versionNo: versionNo ?? draft.versionNo,
  resolutions: resolutions ?? _resolutions,
  outputSha256: _outputHash,
  outputPath: r'C:\Mock\Reytinq_2026-12-04.xlsx',
  archiveSourcePath: r'C:\Mock\archive\source.xlsx',
  archiveOutputPath: r'C:\Mock\archive\output.xlsx',
  actor: _actor,
  review: review,
);

RunReviewSummary _summary({
  int warn = 1,
  int fixed = 2,
  int allowed = 0,
  int decisions = 1,
  int shown = _totalA + _totalB,
}) => RunReviewSummary(
  warnCount: warn,
  fixedRedCount: fixed,
  allowedRedCount: allowed,
  decisionCount: decisions,
  shownTotalMinor: shown,
);

void main() {
  group('draft runs', () {
    test('a draft is saved with its issues and listed for recovery', () async {
      final f = await _build();
      addTearDown(f.db.close);

      final draft = _ok(
        await f.runs.createOrReplaceDraftRun(
          runDate: _date,
          versionNo: 1,
          sourceSha256: _sourceHash,
          parserProfileId: f.profileId,
          issues: _ranking(f).issues,
          resolutions: _resolutions,
          rowsRead: 5,
          rowsApproved: 4,
          actor: _actor,
        ),
      );

      expect(draft.status, RunStatus.draft);
      expect(draft.versionNo, 1);
      expect(draft.runDate, _date);
      final drafts = _ok(await f.runs.findDraftRuns());
      expect(drafts.map((r) => r.id), [draft.id]);
      final detail = _ok(await f.runs.getRunDetail(draft.id));
      expect(detail.issues, hasLength(2));
      expect(detail.rows, isEmpty);
    });

    test('saving again replaces the single draft of the date', () async {
      final f = await _build();
      addTearDown(f.db.close);

      final first = await _draft(f);
      final second = await _draft(f, hash: _otherHash);

      final drafts = _ok(await f.runs.findDraftRuns());
      expect(drafts, hasLength(1));
      expect(drafts.single.id, second.id);
      expect(drafts.single.sourceSha256, _otherHash);
      expect(
        _ok(await f.runs.listRuns()).map((r) => r.id),
        isNot(contains(first.id)),
      );
    });

    test('database allows at most one draft per date', () async {
      final f = await _build();
      addTearDown(f.db.close);
      await _draft(f);

      await expectLater(
        f.db.customStatement(
          "INSERT INTO runs (id, run_date, version_no, status, source_sha256, "
          "parser_profile_id, grand_total_minor, rows_read, rows_approved, "
          "created_at) VALUES ('raw', '2026-12-04', 2, 'draft', '${'d' * 64}', "
          "'${f.profileId}', 0, 0, 0, '2026-12-06T09:00:00.000Z');",
        ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('a draft cannot take the version of a final run', () async {
      final f = await _build();
      addTearDown(f.db.close);
      _ok(await _finalize(f, await _draft(f)));

      final result = await f.runs.createOrReplaceDraftRun(
        runDate: _date,
        versionNo: 1,
        sourceSha256: _sourceHash,
        parserProfileId: f.profileId,
        issues: const [],
        actor: _actor,
      );

      expect(result, _fails(RunFailureCode.versionConflict));
    });

    test('rejects a malformed source hash and an unknown profile', () async {
      final f = await _build();
      addTearDown(f.db.close);

      final badHash = await f.runs.createOrReplaceDraftRun(
        runDate: _date,
        versionNo: 1,
        sourceSha256: 'not-a-hash',
        parserProfileId: f.profileId,
        issues: const [],
        actor: _actor,
      );
      expect(badHash, _fails(RunFailureCode.invalidInput));

      final badProfile = await f.runs.createOrReplaceDraftRun(
        runDate: _date,
        versionNo: 1,
        sourceSha256: _sourceHash,
        parserProfileId: 'missing',
        issues: const [],
        actor: _actor,
      );
      expect(badProfile, _fails(RunFailureCode.invalidInput));
    });
  });

  group('getNextVersionForDate', () {
    test('is 1 without a final run and max final + 1 after', () async {
      final f = await _build();
      addTearDown(f.db.close);
      expect(_ok(await f.runs.getNextVersionForDate(_date)), 1);

      await _draft(f);
      expect(_ok(await f.runs.getNextVersionForDate(_date)), 1);

      final v1 = _ok(await _finalize(f, await _draft(f)));
      expect(_ok(await f.runs.getNextVersionForDate(_date)), 2);
      expect(
        _ok(await f.runs.getNextVersionForDate(LocalDate(2026, 12, 5))),
        1,
      );

      final v2 = await _draft(
        f,
        versionNo: 2,
        reason: 'Düzəliş səbəbi',
        supersedes: v1.id,
      );
      _ok(await _finalize(f, v2));
      expect(_ok(await f.runs.getNextVersionForDate(_date)), 3);
    });
  });

  group('finalizeRun', () {
    test(
      'round-trip stores rows, issues, evidence and flips to final',
      () async {
        final f = await _build();
        addTearDown(f.db.close);
        final draft = await _draft(f);

        final finalRun = _ok(await _finalize(f, draft));

        expect(finalRun.status, RunStatus.finalized);
        expect(finalRun.id, draft.id);
        expect(finalRun.outputSha256, _outputHash);
        expect(finalRun.outputPath, r'C:\Mock\Reytinq_2026-12-04.xlsx');
        expect(finalRun.archiveSourcePath, r'C:\Mock\archive\source.xlsx');
        expect(finalRun.archiveOutputPath, r'C:\Mock\archive\output.xlsx');
        expect(finalRun.grandTotalMinor, _totalA + _totalB);
        expect(finalRun.rowsRead, 5);
        expect(finalRun.rowsApproved, 4);
        expect(finalRun.finalizedAt, isNotNull);

        final detail = _ok(await f.runs.getRunDetail(draft.id));
        expect(detail.rows.map((r) => r.employeeNameSnapshot), [
          _nameA,
          _nameB,
        ]);
        expect(detail.rows.map((r) => r.totalMinor), [_totalA, _totalB]);
        expect(detail.rows.map((r) => r.rank), [1, 2]);
        expect(detail.rows.first.approvedRowCount, 2);
        expect(detail.rows.first.isActiveSnapshot, isTrue);

        expect(detail.issues, hasLength(2));
        final zero = detail.issues.firstWhere(
          (i) => i.issueId == 'zeroAmount:row:4',
        );
        expect(zero.code, 'zeroAmount');
        expect(zero.severity, IssueSeverity.needsConfirmation);
        expect(zero.isResolved, isTrue);
        expect(zero.confirmed, isTrue);
        expect(zero.resolutionReason, 'Sınaq səbəbi');
        expect(zero.resolvedBy, 'op-1');
        expect(zero.resolvedAt, isNotNull);
        expect(zero.rowIndex, 4);
        expect(
          zero.location,
          CellLocation(sheet: 'Sheet1', row: 4, column: 'B'),
        );
        expect(zero.params, {'sheet': 'Sheet1', 'row': '4'});
        final info = detail.issues.firstWhere(
          (i) => i.issueId == 'excludedByStatus:global',
        );
        expect(info.confirmed, isFalse);
        expect(info.resolutionReason, isNull);

        expect(_ok(await f.runs.findDraftRuns()), isEmpty);
      },
    );

    test('draft issues are replaced by the final ranking issues', () async {
      final f = await _build();
      addTearDown(f.db.close);
      final draft = _ok(
        await f.runs.createOrReplaceDraftRun(
          runDate: _date,
          versionNo: 1,
          sourceSha256: _sourceHash,
          parserProfileId: f.profileId,
          issues: [
            ValidationIssue(
              id: 'hiddenStructure:global',
              code: ValidationIssueCode.hiddenStructure,
              severity: IssueSeverity.needsConfirmation,
            ),
          ],
          actor: _actor,
        ),
      );

      _ok(await _finalize(f, draft));

      final detail = _ok(await f.runs.getRunDetail(draft.id));
      expect(
        detail.issues.map((i) => i.issueId),
        unorderedEquals(['zeroAmount:row:4', 'excludedByStatus:global']),
      );
    });

    test('refuses a non-exportable ranking and changes nothing', () async {
      final f = await _build();
      addTearDown(f.db.close);
      final draft = await _draft(f);
      final auditBefore = (await f.db.select(f.db.auditLog).get()).length;

      final result = await _finalize(
        f,
        draft,
        ranking: _ranking(f, exportable: false),
      );

      expect(result, _fails(RunFailureCode.rankingNotExportable));
      final detail = _ok(await f.runs.getRunDetail(draft.id));
      expect(detail.run.status, RunStatus.draft);
      expect(detail.rows, isEmpty);
      expect((await f.db.select(f.db.auditLog).get()).length, auditBefore);
    });

    test('refuses a ranking with another date, hash or version', () async {
      final f = await _build();
      addTearDown(f.db.close);
      final draft = await _draft(f);

      expect(
        await _finalize(
          f,
          draft,
          ranking: _ranking(f, date: LocalDate(2026, 12, 3)),
        ),
        _fails(RunFailureCode.rankingMismatch),
      );
      expect(
        await _finalize(f, draft, hash: _otherHash),
        _fails(RunFailureCode.rankingMismatch),
      );
      expect(
        await _finalize(f, draft, versionNo: 2),
        _fails(RunFailureCode.rankingMismatch),
      );
      expect(
        _ok(await f.runs.getRunDetail(draft.id)).run.status,
        RunStatus.draft,
      );
    });

    test('a second finalizeRun on the same run is refused', () async {
      final f = await _build();
      addTearDown(f.db.close);
      final draft = await _draft(f);
      _ok(await _finalize(f, draft));

      expect(await _finalize(f, draft), _fails(RunFailureCode.notDraft));
      expect(_ok(await f.runs.getRunDetail(draft.id)).rows, hasLength(2));
    });

    test('unknown run and empty evidence paths are refused', () async {
      final f = await _build();
      addTearDown(f.db.close);
      final draft = await _draft(f);

      final unknown = await f.runs.finalizeRun(
        draftRunId: 'missing',
        ranking: _ranking(f),
        sourceSha256: _sourceHash,
        versionNo: 1,
        outputSha256: _outputHash,
        outputPath: 'x',
        archiveSourcePath: 'y',
        archiveOutputPath: 'z',
        actor: _actor,
      );
      expect(unknown, _fails(RunFailureCode.runNotFound));

      final emptyPath = await f.runs.finalizeRun(
        draftRunId: draft.id,
        ranking: _ranking(f),
        sourceSha256: _sourceHash,
        versionNo: 1,
        outputSha256: _outputHash,
        outputPath: 'x',
        archiveSourcePath: '  ',
        archiveOutputPath: 'z',
        actor: _actor,
      );
      expect(emptyPath, _fails(RunFailureCode.invalidInput));
    });
  });

  group('finalizeRun review summary (S29)', () {
    test('is stored with the final run and read back', () async {
      final f = await _build();
      addTearDown(f.db.close);
      final draft = await _draft(f);
      expect(draft.review, isNull);

      _ok(await _finalize(f, draft, review: _summary()));

      final stored = _ok(await f.runs.getRunDetail(draft.id)).run.review!;
      expect(stored.warnCount, 1);
      expect(stored.fixedRedCount, 2);
      expect(stored.allowedRedCount, 0);
      expect(stored.decisionCount, 1);
      expect(stored.shownTotalMinor, _totalA + _totalB);
    });

    test('a run finalized without a summary reads back none', () async {
      final f = await _build();
      addTearDown(f.db.close);
      final run = _ok(await _finalize(f, await _draft(f)));
      expect(_ok(await f.runs.getRunDetail(run.id)).run.review, isNull);
    });

    test('allowed red rows may show another total', () async {
      final f = await _build();
      addTearDown(f.db.close);
      final draft = await _draft(f);
      _ok(await _finalize(f, draft, review: _summary(allowed: 1, shown: 7)));
      final stored = _ok(await f.runs.getRunDetail(draft.id)).run.review!;
      expect(stored.allowedRedCount, 1);
      expect(stored.shownTotalMinor, 7);
    });

    test('without allowed red rows the shown total must be the grand total, '
        'and negative counts are refused; nothing changes', () async {
      final f = await _build();
      addTearDown(f.db.close);
      final draft = await _draft(f);

      expect(
        await _finalize(f, draft, review: _summary(shown: 7)),
        _fails(RunFailureCode.rankingMismatch),
      );
      for (final bad in [
        _summary(warn: -1),
        _summary(fixed: -1),
        _summary(allowed: -1),
        _summary(decisions: -1),
        _summary(allowed: 1, shown: -1),
      ]) {
        expect(
          await _finalize(f, draft, review: bad),
          _fails(RunFailureCode.invalidInput),
        );
      }
      expect(_ok(await f.runs.findDraftRuns()), hasLength(1));
    });

    test('the stored summary of a final run cannot change', () async {
      final f = await _build();
      addTearDown(f.db.close);
      final run = _ok(await _finalize(f, await _draft(f), review: _summary()));
      await expectLater(
        f.db.customStatement(
          "UPDATE runs SET allowed_red_count = 5 WHERE id = '${run.id}';",
        ),
        throwsA(isA<SqliteException>()),
      );
    });
  });

  group('finalizeRun decisions (S16A G2)', () {
    Future<void> expectRefused(
      _Fixture f,
      StoredRun draft,
      Result<StoredRun, AppFailure> result,
      String detail,
    ) async {
      expect(result, _fails(RunFailureCode.decisionMissing));
      expect(((result as Err).error as RunFailure).detailCode, detail);
      final run = _ok(await f.runs.getRunDetail(draft.id)).run;
      expect(run.status, RunStatus.draft);
    }

    test('a resolved issue without a reason is refused', () async {
      final f = await _build();
      addTearDown(f.db.close);
      final draft = await _draft(f);
      final result = await _finalize(
        f,
        draft,
        resolutions: [
          IssueResolution(
            issueId: 'zeroAmount:row:4',
            confirmed: true,
            reason: '  ',
          ),
        ],
      );
      await expectRefused(f, draft, result, 'resolution_reason_missing');
    });

    test('a resolved issue without any resolution is refused', () async {
      final f = await _build();
      addTearDown(f.db.close);
      final draft = await _draft(f);
      final result = await _finalize(f, draft, resolutions: const []);
      await expectRefused(f, draft, result, 'resolution_missing');
    });

    test('a resolution for an issue not in the ranking is refused', () async {
      final f = await _build();
      addTearDown(f.db.close);
      final draft = await _draft(f);
      final result = await _finalize(
        f,
        draft,
        resolutions: [
          ..._resolutions,
          IssueResolution(
            issueId: 'zeroAmount:row:9',
            confirmed: true,
            reason: 'Səbəb',
          ),
        ],
      );
      expect(result, _fails(RunFailureCode.invalidInput));
      expect(
        ((result as Err).error as RunFailure).detailCode,
        'resolution_for_unknown_issue',
      );
    });

    test('a row exclusion is matched through its source issue and stored '
        'with its reason; the audit counts resolved issues', () async {
      final f = await _build();
      addTearDown(f.db.close);
      final draft = await _draft(f);
      final base = _ranking(f);
      final ranking = _ranking(
        f,
        issues: [
          ...base.issues,
          ValidationIssue(
            id: 'userExcludedRow:row:6',
            code: ValidationIssueCode.userExcludedRow,
            severity: IssueSeverity.needsConfirmation,
            rowIndex: 6,
            isResolved: true,
            params: const {
              'sourceIssueId': 'negativeAmount:row:6',
              'amount': '0.00',
            },
          ),
        ],
      );
      final result = await _finalize(
        f,
        draft,
        ranking: ranking,
        resolutions: [
          ..._resolutions,
          IssueResolution(
            issueId: 'negativeAmount:row:6',
            confirmed: true,
            excludeRow: true,
            reason: 'Sınaq istisnası',
          ),
        ],
      );
      _ok(result);

      final detail = _ok(await f.runs.getRunDetail(draft.id));
      final excluded = detail.issues.firstWhere(
        (i) => i.issueId == 'userExcludedRow:row:6',
      );
      expect(excluded.resolutionReason, 'Sınaq istisnası');
      expect(excluded.resolvedBy, 'op-1');
      expect(excluded.resolvedAt, isNotNull);

      final entry = (await f.db.select(f.db.auditLog).get()).lastWhere(
        (e) => e.actionCode == 'run_finalized',
      );
      expect(entry.metadataJson, contains('"resolved_issue_count":2'));
    });
  });

  group('immutability of a final run (SQLite triggers)', () {
    test(
      'runs, run_rows and run_issues of a final run cannot change',
      () async {
        final f = await _build();
        addTearDown(f.db.close);
        final run = _ok(await _finalize(f, await _draft(f)));
        final aborts = throwsA(isA<SqliteException>());

        await expectLater(
          f.db.customStatement(
            "UPDATE runs SET grand_total_minor = 1 WHERE id = '${run.id}';",
          ),
          aborts,
        );
        await expectLater(
          f.db.customStatement("DELETE FROM runs WHERE id = '${run.id}';"),
          aborts,
        );
        await expectLater(
          f.db.customStatement(
            "UPDATE run_rows SET total_minor = 1 WHERE run_id = '${run.id}';",
          ),
          aborts,
        );
        await expectLater(
          f.db.customStatement(
            "DELETE FROM run_issues WHERE run_id = '${run.id}';",
          ),
          aborts,
        );
        final detail = _ok(await f.runs.getRunDetail(run.id));
        expect(detail.run.grandTotalMinor, _totalA + _totalB);
      },
    );

    test('a quarantined run header cannot change either', () async {
      final f = await _build();
      addTearDown(f.db.close);
      final draft = await _draft(f);
      _ok(await f.runs.markRunQuarantined(draft.id, 'crash_recovery', _actor));

      await expectLater(
        f.db.customStatement(
          "UPDATE runs SET status = 'draft' WHERE id = '${draft.id}';",
        ),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        f.db.customStatement("DELETE FROM runs WHERE id = '${draft.id}';"),
        throwsA(isA<SqliteException>()),
      );
    });
  });

  group('markRunQuarantined', () {
    test('quarantines a draft only, with a code-shaped reason', () async {
      final f = await _build();
      addTearDown(f.db.close);
      final draft = await _draft(f);

      expect(
        await f.runs.markRunQuarantined(draft.id, 'Bad reason!', _actor),
        _fails(RunFailureCode.invalidInput),
      );
      final q = _ok(
        await f.runs.markRunQuarantined(draft.id, 'crash_recovery', _actor),
      );
      expect(q.status, RunStatus.quarantined);
      expect(_ok(await f.runs.findDraftRuns()), isEmpty);
      expect(
        await f.runs.markRunQuarantined(draft.id, 'crash_recovery', _actor),
        _fails(RunFailureCode.notDraft),
      );
      expect(
        await f.runs.markRunQuarantined('missing', 'crash_recovery', _actor),
        _fails(RunFailureCode.runNotFound),
      );
    });

    test(
      'a quarantined run frees its version: the day can be redone as v1',
      () async {
        final f = await _build();
        addTearDown(f.db.close);
        final draft = await _draft(f);
        _ok(
          await f.runs.markRunQuarantined(draft.id, 'crash_recovery', _actor),
        );

        final retry = _ok(
          await f.runs.createOrReplaceDraftRun(
            runDate: _date,
            versionNo: 1,
            sourceSha256: _sourceHash,
            parserProfileId: f.profileId,
            issues: const [],
            actor: _actor,
          ),
        );
        final finalRun = _ok(await _finalize(f, retry));
        expect(finalRun.versionNo, 1);
        expect(finalRun.status, RunStatus.finalized);
        // The quarantined evidence is kept untouched next to it.
        final q = _ok(await f.runs.getRunDetail(draft.id));
        expect(q.run.status, RunStatus.quarantined);
      },
    );

    test('two live runs still cannot share a date and version', () async {
      final f = await _build();
      addTearDown(f.db.close);
      final v1 = _ok(await _finalize(f, await _draft(f)));

      await expectLater(
        f.db.customStatement(
          "INSERT INTO runs (id, run_date, version_no, status, source_sha256, "
          "parser_profile_id, grand_total_minor, rows_read, rows_approved, "
          "created_at) VALUES ('raw', '2026-12-04', ${v1.versionNo}, 'draft', "
          "'${'d' * 64}', '${f.profileId}', 0, 0, 0, "
          "'2026-12-06T09:00:00.000Z');",
        ),
        throwsA(isA<SqliteException>()),
      );
    });
  });

  group('corrected v2 runs', () {
    test('v2 supersedes v1 with a reason and leaves v1 intact', () async {
      final f = await _build();
      addTearDown(f.db.close);
      final v1 = _ok(await _finalize(f, await _draft(f)));
      final v1Detail = _ok(await f.runs.getRunDetail(v1.id));

      final v2Draft = await _draft(
        f,
        versionNo: 2,
        hash: _otherHash,
        reason: 'Düzəliş səbəbi',
        supersedes: v1.id,
      );
      final v2 = _ok(await _finalize(f, v2Draft));

      expect(v2.versionNo, 2);
      expect(v2.supersedesRunId, v1.id);
      expect(v2.correctionReason, 'Düzəliş səbəbi');
      final v1After = _ok(await f.runs.getRunDetail(v1.id));
      expect(v1After.run.status, RunStatus.finalized);
      expect(v1After.run.outputSha256, v1Detail.run.outputSha256);
      expect(v1After.rows, hasLength(v1Detail.rows.length));
      final listed = _ok(await f.runs.listRuns());
      expect(listed.map((r) => r.versionNo), [2, 1]);
    });

    test('v2 needs a non-empty reason and the latest final run', () async {
      final f = await _build();
      addTearDown(f.db.close);
      final v1 = _ok(await _finalize(f, await _draft(f)));

      Future<Result<StoredRun, AppFailure>> v2({
        int versionNo = 2,
        String? reason,
        String? supersedes,
      }) => f.runs.createOrReplaceDraftRun(
        runDate: _date,
        versionNo: versionNo,
        sourceSha256: _sourceHash,
        parserProfileId: f.profileId,
        issues: const [],
        correctionReason: reason,
        supersedesRunId: supersedes,
        actor: _actor,
      );

      expect(
        await v2(reason: '   ', supersedes: v1.id),
        _fails(RunFailureCode.correctionReasonRequired),
      );
      expect(
        await v2(supersedes: v1.id),
        _fails(RunFailureCode.correctionReasonRequired),
      );
      expect(
        await v2(reason: 'Səbəb'),
        _fails(RunFailureCode.invalidSupersedesRun),
      );
      expect(
        await v2(reason: 'Səbəb', supersedes: 'missing'),
        _fails(RunFailureCode.invalidSupersedesRun),
      );
      expect(
        await v2(versionNo: 3, reason: 'Səbəb', supersedes: v1.id),
        _fails(RunFailureCode.versionConflict),
      );
      expect(_ok(await f.runs.findDraftRuns()), isEmpty);
    });

    test('v1 may not carry a correction reason or superseded run', () async {
      final f = await _build();
      addTearDown(f.db.close);

      final result = await f.runs.createOrReplaceDraftRun(
        runDate: _date,
        versionNo: 1,
        sourceSha256: _sourceHash,
        parserProfileId: f.profileId,
        issues: const [],
        supersedesRunId: 'x',
        actor: _actor,
      );

      expect(result, _fails(RunFailureCode.invalidSupersedesRun));
    });
  });

  group('audit', () {
    test('chain stays valid and holds no names or amounts', () async {
      final f = await _build();
      addTearDown(f.db.close);
      final v1 = _ok(await _finalize(f, await _draft(f)));
      final v2 = await _draft(
        f,
        versionNo: 2,
        reason: 'Düzəliş səbəbi',
        supersedes: v1.id,
      );
      _ok(await f.runs.markRunQuarantined(v2.id, 'crash_recovery', _actor));

      expect((await f.audit.verifyChain()).isValid, isTrue);
      final entries = await f.db.select(f.db.auditLog).get();
      final codes = entries.map((e) => e.actionCode).toList();
      expect(
        codes,
        containsAll(['run_draft_saved', 'run_finalized', 'run_quarantined']),
      );
      for (final e in entries) {
        final text = '${e.metadataJson} ${e.entityId}';
        for (final forbidden in [
          _nameA,
          _nameB,
          'Düzəliş',
          'Sınaq',
          '$_totalA',
          '$_totalB',
          '${_totalA + _totalB}',
          r'C:\Mock',
        ]) {
          expect(text, isNot(contains(forbidden)), reason: e.actionCode);
        }
      }
    });
  });
}
