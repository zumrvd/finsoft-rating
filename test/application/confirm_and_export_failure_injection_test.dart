import 'dart:io';

import 'package:finsoft_rating/app/export_labels_l10n.dart';
import 'package:finsoft_rating/app/failure_l10n.dart';
import 'package:finsoft_rating/application/ports/app_failure.dart';
import 'package:finsoft_rating/application/ports/file_store.dart';
import 'package:finsoft_rating/application/ports/result_exporter.dart';
import 'package:finsoft_rating/application/ports/run_repository.dart';
import 'package:finsoft_rating/application/use_cases/confirm_and_export.dart';
import 'package:finsoft_rating/application/use_cases/import_day.dart';
import 'package:finsoft_rating/data/excel/excel_result_exporter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rating_core/rating_core.dart';

import '../helpers/export_env.dart';
import '../helpers/failing_ports.dart';

void main() {
  test('happy path: the draft file is written, read back, hashed and '
      'recorded when the result shows; approval archives the source and '
      'the result, finalizes the run and makes a backup', () async {
    final env = await exportEnv();
    final flow = env.flow();
    final file = await writeDefaultDraft(env, flow);
    expect(file.fileName, 'Reytinq_2026-12-02.xlsx');
    expect(env.exported(), ['Reytinq_2026-12-02.xlsx'], reason: 'no .tmp');
    final shaOnDisk =
        (await env.files.sha256OfFile(file.path) as Ok<String, AppFailure>)
            .value;
    expect(shaOnDisk, file.sha256);
    final draft = await env.run();
    expect(draft.status, RunStatus.draft);
    expect(draft.outputPath, file.path);
    expect(draft.outputSha256, file.sha256);

    final outcome = await flow.approve(env.checked, file);
    expect(outcome, isA<ApprovalDone>());
    final done = outcome as ApprovalDone;
    expect(done.backupFailure, isNull);
    final run = await env.run();
    expect(run.status, RunStatus.finalized);
    expect(run.outputSha256, file.sha256);
    expect(run.outputPath, file.path);
    expect(env.archived()..sort(), [
      'Reytinq_2026-12-02.xlsx',
      'source_2026-12-02_v1.xlsx',
    ]);
    final sourceCopy =
        (await env.files.sha256OfFile(run.archiveSourcePath!)
                as Ok<String, AppFailure>)
            .value;
    expect(sourceCopy, env.checked.context.reading.sha256);
    final outputCopy =
        (await env.files.sha256OfFile(run.archiveOutputPath!)
                as Ok<String, AppFailure>)
            .value;
    expect(outputCopy, file.sha256);
    expect(Directory(env.backupDir).listSync(), isNotEmpty);
    expect(
      await env.auditCodes(),
      containsAllInOrder([
        'run_draft_saved',
        'draft_output_recorded',
        'run_finalized',
        'backup_created',
      ]),
    );
    // The result file still matches the in-memory ranking row by row.
    final again = await ExcelResultExporter().verifyFile(
      ExportRequest(
        ranking: env.checked.ranking,
        versionNo: 1,
        sourceSha256: env.checked.context.reading.sha256,
        outputDir: env.exportDir,
        labels: exportLabelsFrom(azL10n),
      ),
      file.path,
    );
    expect(again, isA<Ok<void, AppFailure>>());
  });

  test(
    'step 2: a failed temp write leaves no file and records nothing',
    () async {
      final env = await exportEnv();
      final flow = env.flow(
        exporter: FailingExporter(
          ExcelResultExporter(),
          ExportFailureCode.writeFailed,
        ),
      );
      final written = await flow.writeDraft(
        env.checked,
        baseName: flow.defaultBaseName(env.checked),
      );
      expect(written, isA<Err<DraftFile, AppFailure>>());
      expect(env.exported(), isEmpty);
      final draft = await env.run();
      expect(draft.status, RunStatus.draft);
      expect(draft.outputPath, isNull);
    },
  );

  test(
    'step 3: a read-back mismatch deletes the temp file; no output',
    () async {
      final env = await exportEnv();
      final flow = env.flow(
        exporter: ExcelResultExporter(verifier: (_, _) => 'injected_mismatch'),
      );
      final written = await flow.writeDraft(
        env.checked,
        baseName: flow.defaultBaseName(env.checked),
      );
      final error = (written as Err<DraftFile, AppFailure>).error;
      expect(
        (error as ExportFailure).code,
        ExportFailureCode.roundTripMismatch,
      );
      expect(env.exported(), isEmpty, reason: 'temp file deleted too');
      expect((await env.run()).outputPath, isNull);
    },
  );

  test('step 5: a failed rename leaves no final file', () async {
    final env = await exportEnv();
    final flow = env.flow(
      exporter: FailingExporter(
        ExcelResultExporter(),
        ExportFailureCode.renameFailed,
      ),
    );
    final written = await flow.writeDraft(
      env.checked,
      baseName: flow.defaultBaseName(env.checked),
    );
    expect(written, isA<Err<DraftFile, AppFailure>>());
    expect(env.exported(), isEmpty);
    expect((await env.run()).status, RunStatus.draft);
  });

  test('step 6: a failed archive copy keeps the run a draft and the file in '
      'place; the retry finishes without a second result file', () async {
    final env = await exportEnv();
    final files = FailingFileStore(env.files, failArchive: 1);
    final flow = env.flow(fileStore: files);
    final file = await writeDefaultDraft(env, flow);

    final first = await flow.approve(env.checked, file);
    final failed = first as ApprovalFailed;
    expect(
      (failed.failure as FileStoreFailure).code,
      FileStoreFailureCode.copyFailed,
    );
    expect(
      failureMessage(azL10n, failed.failure),
      isNot(azL10n.failureUnknown),
      reason: 'explained in Azerbaijani',
    );
    expect((await env.run()).status, RunStatus.draft);
    expect(env.exported(), ['Reytinq_2026-12-02.xlsx']);

    final retry = await flow.approve(
      env.checked,
      failed.file,
      archived: failed.archived,
    );
    expect(retry, isA<ApprovalDone>());
    expect(env.exported(), ['Reytinq_2026-12-02.xlsx']);
    expect((await env.run()).status, RunStatus.finalized);
  });

  test('step 7: a failed database transaction after the rename and the '
      'archive keeps the run a draft; the retry reuses the archive copies '
      'and never finalizes twice', () async {
    final env = await exportEnv();
    final runs = FailingRunRepository(env.runs, failFinalize: 1);
    final flow = env.flow(runRepository: runs);
    final file = await writeDefaultDraft(env, flow);

    final first = await flow.approve(env.checked, file);
    final failed = first as ApprovalFailed;
    expect(failed.failure, dbDown);
    expect(failureMessage(azL10n, failed.failure), azL10n.failureDatabase);
    expect(failed.archived, isNotNull);
    expect((await env.run()).status, RunStatus.draft);
    expect(env.archived(), hasLength(2));

    final retry = await flow.approve(
      env.checked,
      failed.file,
      archived: failed.archived,
    );
    expect(retry, isA<ApprovalDone>());
    expect(env.archived(), hasLength(2), reason: 'no second copies');
    expect(env.exported(), ['Reytinq_2026-12-02.xlsx']);

    final third = await flow.approve(env.checked, failed.file);
    expect(third, isA<ApprovalFailed>(), reason: 'already final');
    final finals =
        ((await env.runs.listRuns()) as Ok<List<StoredRun>, AppFailure>).value
            .where((r) => r.status == RunStatus.finalized);
    expect(finals, hasLength(1));
    expect(
      (await env.auditCodes()).where((c) => c == 'run_finalized'),
      hasLength(1),
    );
  });

  test('after the commit a failed backup keeps the run final, reports the '
      'failure and writes backup_failed', () async {
    final env = await exportEnv();
    // A file where the backup folder should be: the backup cannot write.
    final blocked = File(p.join(env.root.path, 'not_a_folder'))
      ..writeAsStringSync('x');
    final flow = env.flow(backupDir: blocked.path);
    final file = await writeDefaultDraft(env, flow);
    final outcome = await flow.approve(env.checked, file);
    final done = outcome as ApprovalDone;
    expect(done.backupFailure, isNotNull);
    expect((await env.run()).status, RunStatus.finalized);
    expect(await env.auditCodes(), contains('backup_failed'));
  });

  test('a draft file edited after it was written is refused; nothing is '
      'archived or finalized', () async {
    final env = await exportEnv();
    final flow = env.flow();
    final file = await writeDefaultDraft(env, flow);
    File(file.path).writeAsBytesSync([1, 2, 3], mode: FileMode.append);
    final outcome = await flow.approve(env.checked, file);
    final failed = outcome as ApprovalFailed;
    expect(
      (failed.failure as ExportFlowFailure).code,
      ExportFlowFailureCode.outputChanged,
    );
    expect(env.archived(), isEmpty);
    expect((await env.run()).status, RunStatus.draft);
  });

  test(
    'an allowed red row is written into the file before approval: the '
    'file shows the edited amount, the run keeps the computed ranking',
    () async {
      final env = await exportEnv();
      final flow = env.flow();
      final file = await writeDefaultDraft(env, flow);
      final top = env.checked.ranking.rankedRows.first;
      final edited = top.total - Money.fromMinorUnits(100);
      final outcome = await flow.approve(
        env.checked,
        file,
        amountOverrides: {top.employeeId: edited},
      );
      final done = outcome as ApprovalDone;
      expect(done.file.sha256, isNot(file.sha256), reason: 'file rewritten');
      expect(done.file.amountOverrides, {top.employeeId: edited});
      expect(env.exported(), [
        'Reytinq_2026-12-02.xlsx',
      ], reason: 'old deleted');
      final request = ExportRequest(
        ranking: env.checked.ranking,
        versionNo: 1,
        sourceSha256: env.checked.context.reading.sha256,
        outputDir: env.exportDir,
        labels: exportLabelsFrom(azL10n),
      );
      expect(
        await ExcelResultExporter().verifyFile(request, done.file.path),
        isA<Err<void, AppFailure>>(),
        reason: 'the file differs from the computed ranking',
      );
      expect(
        await ExcelResultExporter().verifyFile(
          ExportRequest(
            ranking: env.checked.ranking,
            versionNo: 1,
            sourceSha256: env.checked.context.reading.sha256,
            outputDir: env.exportDir,
            labels: exportLabelsFrom(azL10n),
            amountOverrides: {top.employeeId: edited},
          ),
          done.file.path,
        ),
        isA<Ok<void, AppFailure>>(),
      );
      final detail =
          (await env.runs.getRunDetail(done.run.id)
                  as Ok<RunDetail, AppFailure>)
              .value;
      expect(
        detail.rows
            .firstWhere((r) => r.employeeId == top.employeeId)
            .totalMinor,
        top.total.minorUnits,
      );
    },
  );

  test('renaming the draft file renames it on disk, never over another '
      'file, and records the new path', () async {
    final env = await exportEnv();
    final flow = env.flow();
    final file = await writeDefaultDraft(env, flow);
    File(p.join(env.exportDir, 'Gunluk.xlsx')).writeAsStringSync('other');
    final renamed =
        (await flow.renameDraft(env.checked, file, 'Gunluk')
                as Ok<DraftFile, AppFailure>)
            .value;
    expect(renamed.fileName, 'Gunluk_2.xlsx');
    expect(env.exported(), ['Gunluk.xlsx', 'Gunluk_2.xlsx']);
    expect((await env.run()).outputPath, renamed.path);
    expect(await flow.approve(env.checked, renamed), isA<ApprovalDone>());
  });

  test('a new draft file replaces an untouched older one but never an '
      'edited one', () async {
    final env = await exportEnv();
    final flow = env.flow();
    final first = await writeDefaultDraft(env, flow);
    final second =
        (await flow.writeDraft(
                  env.checked,
                  baseName: first.baseName,
                  replacing: first,
                )
                as Ok<DraftFile, AppFailure>)
            .value;
    expect(env.exported(), ['Reytinq_2026-12-02.xlsx']);
    File(second.path).writeAsBytesSync([9], mode: FileMode.append);
    await flow.writeDraft(
      env.checked,
      baseName: second.baseName,
      replacing: second,
    );
    expect(env.exported(), [
      'Reytinq_2026-12-02.xlsx',
      'Reytinq_2026-12-02_2.xlsx',
    ]);
  });

  test('approval refuses a day that is not ready', () async {
    final env = await exportEnv();
    final flow = env.flow();
    final file = await writeDefaultDraft(env, flow);
    final notReady = ImportChecked(
      context: env.checked.context,
      selectedDate: env.checked.selectedDate,
      resolutions: const [],
      ranking: env.checked.ranking,
      draft: null,
      nextVersion: 1,
      latestFinal: null,
    );
    final outcome = await flow.approve(notReady, file);
    expect(
      ((outcome as ApprovalFailed).failure as ExportFlowFailure).code,
      ExportFlowFailureCode.draftMissing,
    );
    expect(env.archived(), isEmpty);
  });
}
