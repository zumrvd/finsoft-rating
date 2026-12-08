import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:rating_core/rating_core.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:uuid/uuid.dart';

import '../../application/ports/actor.dart';
import '../../application/ports/app_failure.dart';
import '../../application/ports/clock.dart';
import '../../application/ports/run_repository.dart';
import '../audit/audit_log_service.dart';
import '../db/app_database.dart';
import '../db/db_failure.dart';

/// Drift-backed [RunRepository]. Every multi-row write (run, rows, issues,
/// audit entry) happens in one transaction, so a failure leaves nothing
/// behind. Once a run is `final` or `quarantined`, SQLite triggers make it
/// and its rows and issues permanent.
final class DriftRunRepository implements RunRepository {
  /// Creates a [DriftRunRepository].
  DriftRunRepository(
    this._db,
    this._audit,
    this._clock, {
    String Function()? nextId,
  }) : _nextId = nextId ?? _uuid.v4;

  static const Uuid _uuid = Uuid();
  static final RegExp _sha256 = RegExp(r'^[0-9a-f]{64}$');
  static final RegExp _reasonCode = RegExp(r'^[a-z][a-z0-9_]{0,63}$');

  static const String _draft = 'draft';
  static const String _final = 'final';
  static const String _quarantined = 'quarantined';

  final AppDatabase _db;
  final AuditLogService _audit;
  final Clock _clock;
  final String Function() _nextId;

  @override
  Future<Result<StoredRun, AppFailure>> createOrReplaceDraftRun({
    required LocalDate runDate,
    required int versionNo,
    required String sourceSha256,
    required String parserProfileId,
    required List<ValidationIssue> issues,
    List<IssueResolution> resolutions = const <IssueResolution>[],
    int rowsRead = 0,
    int rowsApproved = 0,
    String? correctionReason,
    String? supersedesRunId,
    required Actor actor,
  }) {
    if (!_sha256.hasMatch(sourceSha256)) {
      return _invalid('source_sha256');
    }
    if (rowsRead < 0 || rowsApproved < 0 || rowsApproved > rowsRead) {
      return _invalid('row_counts');
    }
    final date = runDate.toIsoString();

    return _guard(
      () => _db.transaction(() async {
        final profile = await (_db.select(
          _db.parserProfiles,
        )..where((t) => t.id.equals(parserProfileId))).getSingleOrNull();
        if (profile == null) {
          return const Err<StoredRun, AppFailure>(
            RunFailure(
              code: RunFailureCode.invalidInput,
              detailCode: 'unknown_parser_profile',
            ),
          );
        }

        final nextVersion = await _nextVersion(date);
        if (versionNo != nextVersion) {
          return Err(
            RunFailure(
              code: RunFailureCode.versionConflict,
              detailCode: 'expected_version_$nextVersion',
            ),
          );
        }

        final String? reason;
        if (versionNo == 1) {
          if (supersedesRunId != null) {
            return const Err(
              RunFailure(
                code: RunFailureCode.invalidSupersedesRun,
                detailCode: 'v1_cannot_supersede',
              ),
            );
          }
          if (correctionReason != null) {
            return const Err(
              RunFailure(
                code: RunFailureCode.invalidInput,
                detailCode: 'v1_has_no_correction_reason',
              ),
            );
          }
          reason = null;
        } else {
          reason = correctionReason?.trim();
          if (reason == null || reason.isEmpty) {
            return const Err(
              RunFailure(code: RunFailureCode.correctionReasonRequired),
            );
          }
          // The corrected run must name the latest final version of the date.
          final superseded = supersedesRunId == null
              ? null
              : await (_db.select(_db.runs)..where(
                      (t) =>
                          t.id.equals(supersedesRunId) &
                          t.runDate.equals(date) &
                          t.status.equals(_final) &
                          t.versionNo.equals(versionNo - 1),
                    ))
                    .getSingleOrNull();
          if (superseded == null) {
            return const Err(
              RunFailure(code: RunFailureCode.invalidSupersedesRun),
            );
          }
        }

        final issueCheck = _checkResolutions(issues, resolutions);
        if (issueCheck != null) return Err(issueCheck);

        // One draft per date: replace it (drafts have no rows yet).
        final existing =
            await (_db.select(_db.runs)..where(
                  (t) => t.runDate.equals(date) & t.status.equals(_draft),
                ))
                .getSingleOrNull();
        if (existing != null) {
          await (_db.delete(
            _db.runIssues,
          )..where((t) => t.runId.equals(existing.id))).go();
          await (_db.delete(
            _db.runRows,
          )..where((t) => t.runId.equals(existing.id))).go();
          await (_db.delete(
            _db.runs,
          )..where((t) => t.id.equals(existing.id))).go();
        }

        final id = _nextId();
        final nowIso = _nowIso();
        await _db
            .into(_db.runs)
            .insert(
              RunsCompanion.insert(
                id: id,
                runDate: date,
                versionNo: versionNo,
                status: _draft,
                sourceSha256: sourceSha256,
                parserProfileId: parserProfileId,
                grandTotalMinor: 0,
                rowsRead: rowsRead,
                rowsApproved: rowsApproved,
                correctionReason: Value(reason),
                supersedesRunId: Value(supersedesRunId),
                createdAt: nowIso,
              ),
            );
        await _insertIssues(id, issues, resolutions, actor, nowIso);

        await _audit.append(
          actorId: actor.id,
          actorRole: actor.role,
          actionCode: 'run_draft_saved',
          entityType: 'run',
          entityId: id,
          metadata: <String, Object?>{
            'run_date': date,
            'version_no': versionNo,
            'issue_count': issues.length,
            'source_sha256': sourceSha256,
            'parser_profile_id': parserProfileId,
            'replaced_run_id': existing?.id,
            'supersedes_run_id': supersedesRunId,
          },
        );
        return Ok(await _loadRun(id));
      }),
    );
  }

  @override
  Future<Result<int, AppFailure>> getNextVersionForDate(LocalDate date) =>
      _guard(() async => Ok(await _nextVersion(date.toIsoString())));

  @override
  Future<Result<List<StoredRun>, AppFailure>> findDraftRuns() =>
      _guard(() async {
        final rows =
            await (_db.select(_db.runs)
                  ..where((t) => t.status.equals(_draft))
                  ..orderBy([(t) => OrderingTerm.asc(t.runDate)]))
                .get();
        return Ok(rows.map(_toRun).toList());
      });

  @override
  Future<Result<StoredRun, AppFailure>> finalizeRun({
    required String draftRunId,
    required RankingResult ranking,
    required String sourceSha256,
    required int versionNo,
    List<IssueResolution> resolutions = const <IssueResolution>[],
    required String outputSha256,
    required String outputPath,
    required String archiveSourcePath,
    required String archiveOutputPath,
    required Actor actor,
    RunReviewSummary? review,
  }) {
    if (!_sha256.hasMatch(outputSha256)) return _invalid('output_sha256');
    if (review != null &&
        (review.warnCount < 0 ||
            review.fixedRedCount < 0 ||
            review.allowedRedCount < 0 ||
            review.decisionCount < 0 ||
            review.shownTotalMinor < 0)) {
      return _invalid('review');
    }
    for (final (name, path) in [
      ('output_path', outputPath),
      ('archive_source_path', archiveSourcePath),
      ('archive_output_path', archiveOutputPath),
    ]) {
      if (path.trim().isEmpty) return _invalid(name);
    }

    return _guard(
      () => _db.transaction(() async {
        final run = await (_db.select(
          _db.runs,
        )..where((t) => t.id.equals(draftRunId))).getSingleOrNull();
        if (run == null) {
          return const Err<StoredRun, AppFailure>(
            RunFailure(code: RunFailureCode.runNotFound),
          );
        }
        if (run.status != _draft) {
          return const Err(RunFailure(code: RunFailureCode.notDraft));
        }
        final reconciliation = ranking.reconciliation;
        if (!ranking.canExport || reconciliation == null) {
          return const Err(
            RunFailure(code: RunFailureCode.rankingNotExportable),
          );
        }
        if (ranking.runDate?.toIsoString() != run.runDate) {
          return _mismatch('run_date');
        }
        if (sourceSha256 != run.sourceSha256) {
          return _mismatch('source_sha256');
        }
        if (versionNo != run.versionNo) return _mismatch('version_no');
        final rowSum = ranking.rankedRows.fold<int>(
          0,
          (sum, r) => sum + r.total.minorUnits,
        );
        final grandTotal = reconciliation.moneyAccounting.rankingTotalSum;
        if (rowSum != grandTotal.minorUnits) return _mismatch('grand_total');
        // Only allowed red rows may make the file show another total.
        if (review != null &&
            review.allowedRedCount == 0 &&
            review.shownTotalMinor != grandTotal.minorUnits) {
          return _mismatch('shown_total');
        }

        final issueCheck = _checkResolutions(
          ranking.issues,
          resolutions,
          requireDecisions: true,
        );
        if (issueCheck != null) return Err(issueCheck);

        final nowIso = _nowIso();
        // Children first, while the run is still a draft: the triggers lock
        // them the moment the status flips.
        await (_db.delete(
          _db.runIssues,
        )..where((t) => t.runId.equals(run.id))).go();
        for (final row in ranking.rankedRows) {
          await _db
              .into(_db.runRows)
              .insert(
                RunRowsCompanion.insert(
                  id: _nextId(),
                  runId: run.id,
                  employeeId: row.employeeId,
                  employeeNameSnapshot: row.displayName,
                  rank: row.rank,
                  totalMinor: row.total.minorUnits,
                  approvedRowCount: row.approvedRowCount,
                  isActiveSnapshot: row.isActive ? 1 : 0,
                ),
              );
        }
        await _insertIssues(run.id, ranking.issues, resolutions, actor, nowIso);

        final accounting = reconciliation.rowAccounting;
        await (_db.update(_db.runs)..where((t) => t.id.equals(run.id))).write(
          RunsCompanion(
            status: const Value(_final),
            outputSha256: Value(outputSha256),
            outputPath: Value(outputPath),
            archiveSourcePath: Value(archiveSourcePath),
            archiveOutputPath: Value(archiveOutputPath),
            grandTotalMinor: Value(grandTotal.minorUnits),
            rowsRead: Value(accounting.rowsRead),
            rowsApproved: Value(accounting.approvedCount),
            finalizedAt: Value(nowIso),
            warnCount: Value(review?.warnCount),
            fixedRedCount: Value(review?.fixedRedCount),
            allowedRedCount: Value(review?.allowedRedCount),
            decisionCount: Value(review?.decisionCount),
            shownTotalMinor: Value(review?.shownTotalMinor),
          ),
        );

        await _audit.append(
          actorId: actor.id,
          actorRole: actor.role,
          actionCode: 'run_finalized',
          entityType: 'run',
          entityId: run.id,
          metadata: <String, Object?>{
            'run_date': run.runDate,
            'version_no': run.versionNo,
            'ranked_row_count': ranking.rankedRows.length,
            'issue_count': ranking.issues.length,
            'resolved_issue_count': ranking.issues
                .where((i) => i.isResolved)
                .length,
            'source_sha256': run.sourceSha256,
            'output_sha256': outputSha256,
            'supersedes_run_id': run.supersedesRunId,
          },
        );
        return Ok(await _loadRun(run.id));
      }),
    );
  }

  @override
  Future<Result<StoredRun, AppFailure>> recordDraftOutput({
    required String draftRunId,
    required String outputPath,
    required String outputSha256,
    required Actor actor,
  }) {
    if (!_sha256.hasMatch(outputSha256)) return _invalid('output_sha256');
    if (outputPath.trim().isEmpty) return _invalid('output_path');
    return _guard(
      () => _db.transaction(() async {
        final run = await (_db.select(
          _db.runs,
        )..where((t) => t.id.equals(draftRunId))).getSingleOrNull();
        if (run == null) {
          return const Err<StoredRun, AppFailure>(
            RunFailure(code: RunFailureCode.runNotFound),
          );
        }
        if (run.status != _draft) {
          return const Err(RunFailure(code: RunFailureCode.notDraft));
        }
        await (_db.update(_db.runs)..where((t) => t.id.equals(run.id))).write(
          RunsCompanion(
            outputPath: Value(outputPath),
            outputSha256: Value(outputSha256),
          ),
        );
        await _audit.append(
          actorId: actor.id,
          actorRole: actor.role,
          actionCode: 'draft_output_recorded',
          entityType: 'run',
          entityId: run.id,
          metadata: <String, Object?>{
            'run_date': run.runDate,
            'version_no': run.versionNo,
            'output_sha256': outputSha256,
          },
        );
        return Ok(await _loadRun(run.id));
      }),
    );
  }

  @override
  Future<Result<StoredRun, AppFailure>> markRunQuarantined(
    String draftRunId,
    String reasonCode,
    Actor actor,
  ) {
    if (!_reasonCode.hasMatch(reasonCode)) return _invalid('reason_code');
    return _guard(
      () => _db.transaction(() async {
        final run = await (_db.select(
          _db.runs,
        )..where((t) => t.id.equals(draftRunId))).getSingleOrNull();
        if (run == null) {
          return const Err<StoredRun, AppFailure>(
            RunFailure(code: RunFailureCode.runNotFound),
          );
        }
        if (run.status != _draft) {
          return const Err(RunFailure(code: RunFailureCode.notDraft));
        }
        await (_db.update(_db.runs)..where((t) => t.id.equals(run.id))).write(
          const RunsCompanion(status: Value(_quarantined)),
        );
        await _audit.append(
          actorId: actor.id,
          actorRole: actor.role,
          actionCode: 'run_quarantined',
          entityType: 'run',
          entityId: run.id,
          metadata: <String, Object?>{
            'run_date': run.runDate,
            'version_no': run.versionNo,
            'reason_code': reasonCode,
          },
        );
        return Ok(await _loadRun(run.id));
      }),
    );
  }

  @override
  Future<Result<List<StoredRun>, AppFailure>> listRuns() => _guard(() async {
    final rows =
        await (_db.select(_db.runs)..orderBy([
              (t) => OrderingTerm.desc(t.runDate),
              (t) => OrderingTerm.desc(t.versionNo),
              (t) => OrderingTerm.desc(t.createdAt),
            ]))
            .get();
    return Ok(rows.map(_toRun).toList());
  });

  @override
  Future<Result<RunDetail, AppFailure>> getRunDetail(String runId) =>
      _guard(() async {
        final run = await (_db.select(
          _db.runs,
        )..where((t) => t.id.equals(runId))).getSingleOrNull();
        if (run == null) {
          return const Err(RunFailure(code: RunFailureCode.runNotFound));
        }
        final rows =
            await (_db.select(_db.runRows)
                  ..where((t) => t.runId.equals(runId))
                  ..orderBy([
                    (t) => OrderingTerm.asc(t.rank),
                    (t) => OrderingTerm.asc(t.employeeId),
                  ]))
                .get();
        final issues =
            await (_db.select(_db.runIssues)
                  ..where((t) => t.runId.equals(runId))
                  ..orderBy([
                    (t) => OrderingTerm.asc(const CustomExpression('rowid')),
                  ]))
                .get();
        return Ok(
          RunDetail(
            run: _toRun(run),
            rows: rows.map(_toRow).toList(),
            issues: issues.map(_toIssue).toList(),
          ),
        );
      });

  Future<int> _nextVersion(String date) async {
    final maxVersion = _db.runs.versionNo.max();
    final latest =
        await (_db.selectOnly(_db.runs)
              ..addColumns([maxVersion])
              ..where(
                _db.runs.runDate.equals(date) & _db.runs.status.equals(_final),
              ))
            .map((r) => r.read(maxVersion))
            .getSingle();
    return (latest ?? 0) + 1;
  }

  /// The resolution ID that decides [issue]: a row exclusion is decided by
  /// the resolution of the issue that caused it (`sourceIssueId`).
  static String _decisionKey(ValidationIssue issue) =>
      issue.code == ValidationIssueCode.userExcludedRow
      ? issue.params['sourceIssueId'] ?? issue.id
      : issue.id;

  /// Fails closed when a resolution names an issue that is not in [issues].
  /// With [requireDecisions] (finalizing), every resolved issue must also
  /// carry a resolution with a non-empty reason.
  static RunFailure? _checkResolutions(
    List<ValidationIssue> issues,
    List<IssueResolution> resolutions, {
    bool requireDecisions = false,
  }) {
    final keys = {for (final i in issues) _decisionKey(i)};
    for (final r in resolutions) {
      if (!keys.contains(r.issueId)) {
        return const RunFailure(
          code: RunFailureCode.invalidInput,
          detailCode: 'resolution_for_unknown_issue',
        );
      }
    }
    if (!requireDecisions) return null;
    final byId = {for (final r in resolutions) r.issueId: r};
    for (final issue in issues.where((i) => i.isResolved)) {
      final resolution = byId[_decisionKey(issue)];
      if (resolution == null) {
        return const RunFailure(
          code: RunFailureCode.decisionMissing,
          detailCode: 'resolution_missing',
        );
      }
      if (resolution.reason.trim().isEmpty) {
        return const RunFailure(
          code: RunFailureCode.decisionMissing,
          detailCode: 'resolution_reason_missing',
        );
      }
    }
    return null;
  }

  Future<void> _insertIssues(
    String runId,
    List<ValidationIssue> issues,
    List<IssueResolution> resolutions,
    Actor actor,
    String nowIso,
  ) async {
    final byId = {for (final r in resolutions) r.issueId: r};
    for (final issue in issues) {
      final resolution = byId[_decisionKey(issue)];
      final reason = resolution?.reason.trim();
      final location = issue.location;
      await _db
          .into(_db.runIssues)
          .insert(
            RunIssuesCompanion.insert(
              id: _nextId(),
              runId: runId,
              issueCode: issue.code.name,
              severity: _severityToDb(issue.severity),
              locationJson: Value(
                location == null
                    ? null
                    : jsonEncode(<String, Object?>{
                        'sheet': location.sheet,
                        'row': location.row,
                        'column': location.column,
                      }),
              ),
              paramsJson: jsonEncode(<String, Object?>{
                'issueId': issue.id,
                'params': issue.params,
                'rowIndex': issue.rowIndex,
                'isResolved': issue.isResolved,
                if (resolution != null)
                  'resolution': <String, Object?>{
                    'mappedEmployeeId': resolution.mappedEmployeeId,
                    'excludeRow': resolution.excludeRow,
                  },
              }),
              confirmed: resolution?.confirmed ?? false ? 1 : 0,
              resolutionReason: Value(
                reason == null || reason.isEmpty ? null : reason,
              ),
              resolvedBy: Value(resolution == null ? null : actor.id),
              resolvedAt: Value(resolution == null ? null : nowIso),
            ),
          );
    }
  }

  Future<StoredRun> _loadRun(String id) async => _toRun(
    await (_db.select(_db.runs)..where((t) => t.id.equals(id))).getSingle(),
  );

  String _nowIso() => _clock.nowUtc().toUtc().toIso8601String();

  static String _severityToDb(IssueSeverity s) => switch (s) {
    IssueSeverity.blocking => 'blocking',
    IssueSeverity.needsConfirmation => 'needs_confirmation',
    IssueSeverity.info => 'info',
  };

  static IssueSeverity _severityFromDb(String s) => switch (s) {
    'blocking' => IssueSeverity.blocking,
    'needs_confirmation' => IssueSeverity.needsConfirmation,
    'info' => IssueSeverity.info,
    _ => throw DbFailure(
      code: DbFailureCode.corruptDatabase,
      operation: 'read_run_issue',
      detailCode: 'unknown_severity',
    ),
  };

  static RunStatus _statusFromDb(String s) => switch (s) {
    _draft => RunStatus.draft,
    _final => RunStatus.finalized,
    _quarantined => RunStatus.quarantined,
    _ => throw DbFailure(
      code: DbFailureCode.corruptDatabase,
      operation: 'read_run',
      detailCode: 'unknown_status',
    ),
  };

  static LocalDate _dateFromDb(String s) =>
      LocalDate.tryParse(s) ??
      (throw const DbFailure(
        code: DbFailureCode.corruptDatabase,
        operation: 'read_run',
        detailCode: 'invalid_run_date',
      ));

  static StoredRun _toRun(RunRecord r) => StoredRun(
    id: r.id,
    runDate: _dateFromDb(r.runDate),
    versionNo: r.versionNo,
    status: _statusFromDb(r.status),
    sourceSha256: r.sourceSha256,
    parserProfileId: r.parserProfileId,
    grandTotalMinor: r.grandTotalMinor,
    rowsRead: r.rowsRead,
    rowsApproved: r.rowsApproved,
    createdAt: DateTime.parse(r.createdAt).toUtc(),
    outputSha256: r.outputSha256,
    outputPath: r.outputPath,
    archiveSourcePath: r.archiveSourcePath,
    archiveOutputPath: r.archiveOutputPath,
    correctionReason: r.correctionReason,
    supersedesRunId: r.supersedesRunId,
    finalizedAt: r.finalizedAt == null
        ? null
        : DateTime.parse(r.finalizedAt!).toUtc(),
    review: _reviewOf(r),
  );

  static RunReviewSummary? _reviewOf(RunRecord r) {
    final warn = r.warnCount;
    final fixed = r.fixedRedCount;
    final allowed = r.allowedRedCount;
    final decisions = r.decisionCount;
    final shown = r.shownTotalMinor;
    if (warn == null ||
        fixed == null ||
        allowed == null ||
        decisions == null ||
        shown == null) {
      return null;
    }
    return RunReviewSummary(
      warnCount: warn,
      fixedRedCount: fixed,
      allowedRedCount: allowed,
      decisionCount: decisions,
      shownTotalMinor: shown,
    );
  }

  static StoredRunRow _toRow(RunRowRecord r) => StoredRunRow(
    employeeId: r.employeeId,
    employeeNameSnapshot: r.employeeNameSnapshot,
    rank: r.rank,
    totalMinor: r.totalMinor,
    approvedRowCount: r.approvedRowCount,
    isActiveSnapshot: r.isActiveSnapshot == 1,
  );

  static StoredRunIssue _toIssue(RunIssueRecord r) {
    final payload = jsonDecode(r.paramsJson) as Map<String, Object?>;
    final params = (payload['params']! as Map<String, Object?>).map(
      (k, v) => MapEntry(k, v! as String),
    );
    final loc = r.locationJson == null
        ? null
        : jsonDecode(r.locationJson!) as Map<String, Object?>;
    return StoredRunIssue(
      issueId: payload['issueId']! as String,
      code: r.issueCode,
      severity: _severityFromDb(r.severity),
      params: params,
      isResolved: payload['isResolved']! as bool,
      rowIndex: payload['rowIndex'] as int?,
      location: loc == null
          ? null
          : CellLocation(
              sheet: loc['sheet']! as String,
              row: loc['row']! as int,
              column: loc['column'] as String?,
            ),
      confirmed: r.confirmed == 1,
      resolutionReason: r.resolutionReason,
      resolvedBy: r.resolvedBy,
      resolvedAt: r.resolvedAt == null
          ? null
          : DateTime.parse(r.resolvedAt!).toUtc(),
    );
  }

  static Future<Result<StoredRun, AppFailure>> _invalid(String detail) =>
      Future.value(
        Err(RunFailure(code: RunFailureCode.invalidInput, detailCode: detail)),
      );

  static Err<StoredRun, AppFailure> _mismatch(String detail) =>
      Err(RunFailure(code: RunFailureCode.rankingMismatch, detailCode: detail));

  static Future<Result<T, AppFailure>> _guard<T>(
    Future<Result<T, AppFailure>> Function() body,
  ) async {
    try {
      return await body();
    } on SqliteException catch (e) {
      // 2067 = SQLITE_CONSTRAINT_UNIQUE: a (run_date, version_no) clash.
      return Err(
        RunFailure(
          code: e.extendedResultCode == 2067
              ? RunFailureCode.versionConflict
              : RunFailureCode.databaseError,
          detailCode: 'sqlite_${e.extendedResultCode}',
          cause: e,
        ),
      );
    } on DbFailure catch (e) {
      return Err(
        RunFailure(
          code: RunFailureCode.databaseError,
          detailCode: e.detailCode,
          cause: e,
        ),
      );
    }
  }
}
