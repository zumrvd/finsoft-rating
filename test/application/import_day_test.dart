import 'dart:convert';
import 'dart:io';

import 'package:finsoft_rating/app/failure_l10n.dart';
import 'package:finsoft_rating/application/ports/actor.dart';
import 'package:finsoft_rating/application/ports/app_failure.dart';
import 'package:finsoft_rating/application/ports/clock.dart';
import 'package:finsoft_rating/application/ports/parser_profile.dart';
import 'package:finsoft_rating/application/ports/profile_repository.dart';
import 'package:finsoft_rating/application/ports/run_repository.dart';
import 'package:finsoft_rating/application/ports/sales_source.dart';
import 'package:finsoft_rating/application/use_cases/import_day.dart';
import 'package:finsoft_rating/data/audit/audit_log_service.dart';
import 'package:finsoft_rating/data/db/app_database.dart';
import 'package:finsoft_rating/data/excel/excel_gate_failure.dart';
import 'package:finsoft_rating/data/excel/excel_sales_source.dart';
import 'package:finsoft_rating/data/files/local_file_store.dart';
import 'package:finsoft_rating/data/repositories/drift_profile_repository.dart';
import 'package:finsoft_rating/data/repositories/drift_roster_repository.dart';
import 'package:finsoft_rating/data/repositories/drift_run_repository.dart';
import 'package:finsoft_rating/data/repositories/drift_settings_repository.dart';
import 'package:finsoft_rating/data/seed/mock_roster_seed.dart';
import 'package:finsoft_rating/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rating_core/rating_core.dart';

final class _FixedClock implements Clock {
  @override
  DateTime nowUtc() => DateTime.utc(2026, 12, 2, 18);
}

const _actor = Actor(id: 'op-1', role: 'manager');
final LocalDate _d1 = LocalDate(2026, 12, 1);
final LocalDate _d2 = LocalDate(2026, 12, 2);

String _fixture(String name) => p.join('test', 'fixtures', name);

final class _Env {
  _Env(this.db, this.temp, this.importDay, this.profiles, this.runs);
  final AppDatabase db;
  final Directory temp;
  final ImportDay importDay;
  final DriftProfileRepository profiles;
  final DriftRunRepository runs;

  List<FileSystemEntity> staged() =>
      temp.existsSync() ? temp.listSync(recursive: true) : const [];
}

Future<_Env> _env() async {
  final clock = _FixedClock();
  final db = AppDatabase.inMemory(nowUtc: clock.nowUtc);
  addTearDown(db.close);
  final temp = Directory.systemTemp.createTempSync('finsoft_import_');
  addTearDown(() {
    if (temp.existsSync()) temp.deleteSync(recursive: true);
  });
  final audit = AuditLogService(db, nowUtc: clock.nowUtc);
  final profiles = DriftProfileRepository(db, audit, clock);
  final roster = DriftRosterRepository(db, audit, clock);
  final runs = DriftRunRepository(db, audit, clock);
  expect(
    await profiles.ensureDefaultProfileExists(_actor),
    isA<Ok<Object?, AppFailure>>(),
  );
  for (final name in mockRosterNames) {
    expect(
      await roster.createEmployee(fullName: name, actor: _actor),
      isA<Ok<Object?, AppFailure>>(),
    );
  }
  final files = LocalFileStore(clock);
  final importDay = ImportDay(
    profiles: profiles,
    roster: roster,
    settings: DriftSettingsRepository(db, audit, clock),
    runs: runs,
    salesSource: ExcelSalesSource(files),
    fileStore: files,
    tempRootDir: temp.path,
    actor: _actor,
  );
  return _Env(db, temp, importDay, profiles, runs);
}

T _as<T>(ImportOutcome outcome) {
  expect(outcome, isA<T>());
  return outcome as T;
}

Future<int> _profileVersions(_Env env) async =>
    (await env.profiles.listProfiles() as Ok<List<Object?>, AppFailure>)
        .value
        .length;

Future<List<StoredRun>> _drafts(_Env env) async =>
    (await env.runs.findDraftRuns() as Ok<List<StoredRun>, AppFailure>).value;

void main() {
  final l10n = lookupAppLocalizations(const Locale('az'));

  test('a file with two dates asks for the date; choosing 2026-12-02 builds '
      'the ranking and saves a draft run at once', () async {
    final env = await _env();
    final pending = _as<ImportNeedsDateSelection>(
      await env.importDay.run(sourcePath: _fixture('finsoft_mock_basic.xlsx')),
    );
    expect(pending.dates, [_d1, _d2]);
    expect(await _drafts(env), isEmpty, reason: 'no draft before a date');

    final checked = _as<ImportChecked>(
      await env.importDay.selectDate(pending, _d2),
    );
    expect(checked.ranking.runDate, _d2);
    expect(checked.selectedDate, _d2);
    expect(checked.nextVersion, 1);
    expect(checked.latestFinal, isNull);
    // A-018: the file spells every name exactly as the roster, so every
    // row matches and the day is ready.
    expect(
      checked.ranking.issues.map((i) => i.code),
      isNot(contains(ValidationIssueCode.unresolvedEmployee)),
    );
    expect(checked.stage, ImportStage.ready);

    final draft = checked.draft!;
    expect(draft.status, RunStatus.draft);
    expect(draft.runDate, _d2);
    expect(draft.versionNo, 1);
    expect(draft.sourceSha256, checked.context.reading.sha256);
    expect(draft.parserProfileId, checked.context.profileRecord.id);
    expect((await _drafts(env)).map((r) => r.id), [draft.id]);
    expect(
      File(checked.context.reading.stagedPath).existsSync(),
      isTrue,
      reason: 'the staged copy is kept for the archive (S25)',
    );

    await env.importDay.discard(checked.context);
    expect(File(checked.context.reading.stagedPath).existsSync(), isFalse);
  });

  test('a date that is not in the file is refused', () async {
    final env = await _env();
    final pending = _as<ImportNeedsDateSelection>(
      await env.importDay.run(sourcePath: _fixture('finsoft_mock_basic.xlsx')),
    );
    final failed = _as<ImportFailed>(
      await env.importDay.selectDate(pending, LocalDate(2026, 11, 30)),
    );
    expect(
      (failed.failure as ImportFailure).code,
      ImportFailureCode.dateNotInFile,
    );
    expect(
      failureMessage(l10n, failed.failure),
      l10n.failureImportDateNotInFile,
    );
  });

  test('unrecognized headers come back as found vs expected, with no guess '
      'and nothing saved; the mapping saves a new profile version and the '
      're-run reads the file', () async {
    final env = await _env();
    final path = _fixture('finsoft_mock_unrecognized_headers.xlsx');
    final layout = _as<ImportUnrecognizedLayout>(
      await env.importDay.run(sourcePath: path),
    );
    expect(layout.sourcePath, path);
    expect(layout.layout.problem, LayoutProblem.requiredColumnsNotFound);
    expect(layout.layout.foundHeadersByRow[1]!.values, [
      'Sənəd №',
      'Filial',
      'Kateqoriya',
      'Say',
    ]);
    expect(layout.layout.missingColumns, {
      SalesColumn.employeeName,
      SalesColumn.amount,
      SalesColumn.date,
    });
    expect(await _profileVersions(env), 1);
    expect(await _drafts(env), isEmpty);
    expect(env.staged(), isEmpty, reason: 'the staged copy is deleted');

    final saved = await env.importDay.saveColumnMapping(layout, {
      SalesColumn.employeeName: 'Filial',
      SalesColumn.amount: 'Say',
      SalesColumn.date: 'Kateqoriya',
      SalesColumn.status: null,
      SalesColumn.employeeId: null,
      SalesColumn.saleId: 'Sənəd №',
    });
    final record = (saved as Ok<ParserProfileRecord, AppFailure>).value;
    expect(await _profileVersions(env), 2);
    final active =
        (await env.profiles.getActiveProfile()
                as Ok<ParserProfileRecord, AppFailure>)
            .value;
    expect(active.id, record.id);
    expect(active.versionNo, 2);
    final profile =
        (ParserProfile.fromJsonString(active.configJson)
                as Ok<ParserProfile, ProfileFailure>)
            .value;
    expect(profile.columnAliases[SalesColumn.employeeName], ['Filial']);
    expect(profile.columnAliases[SalesColumn.status], isEmpty);
    expect(profile.columnAliases[SalesColumn.saleId], ['Sənəd №']);
    expect(
      profile.approvedStatuses,
      layout.profile.approvedStatuses,
      reason: 'only the columns change',
    );

    // The file is now read; its "dates" are letters, so the core blocks
    // them row by row instead of anything being guessed.
    final checked = _as<ImportChecked>(
      await env.importDay.run(sourcePath: path),
    );
    expect(
      checked.ranking.issues.map((i) => i.code),
      contains(ValidationIssueCode.unparseableDate),
    );
    expect(checked.stage, ImportStage.blocked);
    expect(checked.draft, isNull, reason: 'no run date, so no draft');
  });

  test('mapping a renamed layout back to its real headers saves a version '
      'and the re-import continues to the date question', () async {
    final env = await _env();
    final wrong = ParserProfile.defaultMockProfile().toJson()
      ..['columnAliases'] = <String, Object?>{
        'employeeName': ['Xodim'],
        'amount': ['Cəm'],
        'date': ['Gün'],
        'status': ['Vəziyyət'],
        'employeeId': <String>[],
        'saleId': <String>[],
      };
    final wrongProfile =
        (ParserProfile.fromJson(wrong) as Ok<ParserProfile, ProfileFailure>)
            .value;
    expect(
      await env.profiles.saveNewProfileVersion(
        name: 'default',
        configJson: jsonEncode(wrongProfile.toJson()),
        actor: _actor,
      ),
      isA<Ok<Object?, AppFailure>>(),
    );
    final path = _fixture('finsoft_mock_basic.xlsx');
    final layout = _as<ImportUnrecognizedLayout>(
      await env.importDay.run(sourcePath: path),
    );
    expect(layout.profileRecord.versionNo, 2);

    expect(
      await env.importDay.saveColumnMapping(layout, {
        SalesColumn.employeeName: 'Employee',
        SalesColumn.amount: 'Amount',
        SalesColumn.date: 'Date',
        SalesColumn.status: 'Status',
      }),
      isA<Ok<Object?, AppFailure>>(),
    );
    expect(await _profileVersions(env), 3);
    final pending = _as<ImportNeedsDateSelection>(
      await env.importDay.run(sourcePath: path),
    );
    expect(pending.dates, [_d1, _d2]);
  });

  test(
    'an incomplete or duplicate mapping is refused and saves nothing',
    () async {
      final env = await _env();
      final layout = _as<ImportUnrecognizedLayout>(
        await env.importDay.run(
          sourcePath: _fixture('finsoft_mock_unrecognized_headers.xlsx'),
        ),
      );
      final missing = await env.importDay.saveColumnMapping(layout, {
        SalesColumn.employeeName: 'Filial',
        SalesColumn.amount: 'Say',
        SalesColumn.date: '  ',
      });
      final e1 =
          (missing as Err<ParserProfileRecord, AppFailure>).error
              as ImportFailure;
      expect(e1.code, ImportFailureCode.mappingRequiredMissing);
      expect(e1.detailCode, 'date');
      expect(failureMessage(l10n, e1), l10n.failureMappingRequiredMissing);

      final duplicate = await env.importDay.saveColumnMapping(layout, {
        SalesColumn.employeeName: 'Filial',
        SalesColumn.amount: 'Say',
        SalesColumn.date: 'FİLİAL',
      });
      final e2 =
          (duplicate as Err<ParserProfileRecord, AppFailure>).error
              as ImportFailure;
      expect(e2.code, ImportFailureCode.mappingDuplicateHeader);
      expect(failureMessage(l10n, e2), l10n.failureMappingDuplicateHeader);
      expect(await _profileVersions(env), 1);
    },
  );

  test('a hostile .xlsm fails closed with its localized message and leaves '
      'nothing behind', () async {
    final env = await _env();
    final failed = _as<ImportFailed>(
      await env.importDay.run(sourcePath: _fixture('hostile_macro.xlsm')),
    );
    final failure = failed.failure as ExcelGateFailure;
    expect(failure.code, ExcelGateFailureCode.extensionNotXlsx);
    expect(failureMessage(l10n, failure), l10n.failureFileNotXlsx);
    expect(await _drafts(env), isEmpty);
    expect(env.staged(), isEmpty);
  });

  test('a macro file renamed to .xlsx fails closed too', () async {
    final env = await _env();
    final failed = _as<ImportFailed>(
      await env.importDay.run(
        sourcePath: _fixture('hostile_macro_as_xlsx.xlsx'),
      ),
    );
    expect(
      (failed.failure as ExcelGateFailure).code,
      ExcelGateFailureCode.macroNotAllowed,
    );
    expect(failureMessage(l10n, failed.failure), l10n.failureFileMacro);
  });

  test('a missing status column needs explicit confirmation; the confirmed '
      'reason is saved on the draft and the day becomes ready', () async {
    final env = await _env();
    final checked = _as<ImportChecked>(
      await env.importDay.run(
        sourcePath: _fixture('finsoft_mock_no_status_col.xlsx'),
      ),
    );
    final issue = checked.pendingMissingStatus;
    expect(issue, isNotNull);
    expect(issue!.severity, IssueSeverity.needsConfirmation);
    expect(checked.stage, ImportStage.needsConfirmation);
    expect(checked.ranking.canExport, isFalse);

    final confirmed = _as<ImportChecked>(
      await env.importDay.applyResolutions(checked, [
        IssueResolution(
          issueId: issue.id,
          confirmed: true,
          reason: 'Bu hesabatda status sütunu olmur',
        ),
      ]),
    );
    expect(confirmed.pendingMissingStatus, isNull);
    expect(confirmed.stage, ImportStage.ready);
    expect(confirmed.ranking.canExport, isTrue);
    expect(confirmed.draft!.id, isNot(checked.draft!.id));
    expect((await _drafts(env)).map((r) => r.id), [confirmed.draft!.id]);

    final detail =
        (await env.runs.getRunDetail(confirmed.draft!.id)
                as Ok<RunDetail, AppFailure>)
            .value;
    final saved = detail.issues.singleWhere(
      (i) => i.code == ValidationIssueCode.missingStatusColumn.name,
    );
    expect(saved.confirmed, isTrue);
    expect(saved.resolutionReason, 'Bu hesabatda status sütunu olmur');
  });

  test('a date that already has a final run is reported at once and no v1 '
      'draft is written over it', () async {
    final env = await _env();
    final path = _fixture('finsoft_mock_no_status_col.xlsx');
    final first = _as<ImportChecked>(await env.importDay.run(sourcePath: path));
    final resolution = IssueResolution(
      issueId: first.pendingMissingStatus!.id,
      confirmed: true,
      reason: 'Status sütunu yoxdur',
    );
    final ready = _as<ImportChecked>(
      await env.importDay.applyResolutions(first, [resolution]),
    );
    final finalized = await env.runs.finalizeRun(
      draftRunId: ready.draft!.id,
      ranking: ready.ranking,
      sourceSha256: ready.context.reading.sha256,
      versionNo: 1,
      resolutions: [resolution],
      outputSha256: 'a' * 64,
      outputPath: p.join(env.temp.path, 'Reytinq_2026-12-02.xlsx'),
      archiveSourcePath: p.join(env.temp.path, 'archive', 'source.xlsx'),
      archiveOutputPath: p.join(env.temp.path, 'archive', 'result.xlsx'),
      actor: _actor,
    );
    final finalRun = (finalized as Ok<StoredRun, AppFailure>).value;

    final again = _as<ImportChecked>(await env.importDay.run(sourcePath: path));
    expect(again.nextVersion, 2);
    expect(again.latestFinal?.id, finalRun.id);
    expect(again.draft, isNull);
    expect(await _drafts(env), isEmpty);
  });

  test('confirming the missing status column needs a reason', () async {
    final env = await _env();
    final checked = _as<ImportChecked>(
      await env.importDay.run(
        sourcePath: _fixture('finsoft_mock_no_status_col.xlsx'),
      ),
    );
    final blank = _as<ImportFailed>(
      await env.importDay.confirmMissingStatusColumn(checked, '   '),
    );
    expect(
      (blank.failure as ImportFailure).code,
      ImportFailureCode.reasonRequired,
    );
    expect(failureMessage(l10n, blank.failure), l10n.reasonRequired);

    final ok = _as<ImportChecked>(
      await env.importDay.confirmMissingStatusColumn(checked, '  Statussuz  '),
    );
    expect(ok.stage, ImportStage.ready);
    expect(ok.resolutions.single.reason, 'Statussuz');

    final again = _as<ImportFailed>(
      await env.importDay.confirmMissingStatusColumn(ok, 'Yenə'),
    );
    expect(
      (again.failure as ImportFailure).code,
      ImportFailureCode.nothingToConfirm,
    );
  });
}
