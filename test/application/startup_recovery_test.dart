import 'dart:io';

import 'package:finsoft_rating/app/startup.dart';
import 'package:finsoft_rating/application/ports/run_repository.dart';
import 'package:finsoft_rating/application/services/startup_recovery_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rating_core/rating_core.dart';

import '../helpers/export_env.dart';

StartupRecoveryService _service(ExportEnv env) => StartupRecoveryService(
  runs: env.runs,
  fileStore: env.files,
  exportDir: env.exportDir,
  actor: exportActor,
);

void main() {
  test('an untouched draft file from an interrupted session is deleted and '
      'the draft is quarantined, never finished', () async {
    final env = await exportEnv();
    final flow = env.flow();
    await writeDefaultDraft(env, flow);

    final report = await _service(env).recover();
    expect(report.failure, isNull);
    expect(report.quarantinedDates, [LocalDate(2026, 12, 2)]);
    expect(report.removedFiles, ['Reytinq_2026-12-02.xlsx']);
    expect(report.keptFiles, isEmpty);
    expect(report.hasNotice, isTrue);
    expect(env.exported(), isEmpty);
    expect((await env.run()).status, RunStatus.quarantined);
    expect(env.archived(), isEmpty);
    expect(await env.auditCodes(), contains('run_quarantined'));
  });

  test('a draft file the user changed is kept and listed', () async {
    final env = await exportEnv();
    final flow = env.flow();
    final file = await writeDefaultDraft(env, flow);
    File(file.path).writeAsBytesSync([7], mode: FileMode.append);

    final report = await _service(env).recover();
    expect(report.keptFiles, ['Reytinq_2026-12-02.xlsx']);
    expect(report.removedFiles, isEmpty);
    expect(env.exported(), ['Reytinq_2026-12-02.xlsx']);
    expect((await env.run()).status, RunStatus.quarantined);
  });

  test('a draft whose file was never written is still quarantined', () async {
    final env = await exportEnv();
    final report = await _service(env).recover();
    expect(report.quarantinedDates, [LocalDate(2026, 12, 2)]);
    expect(report.removedFiles, isEmpty);
    expect((await env.run()).status, RunStatus.quarantined);
  });

  test('leftover export temp files are deleted; other files stay', () async {
    final env = await exportEnv();
    File(
      p.join(env.exportDir, 'Reytinq_2026-12-02.xlsx.tmp'),
    ).writeAsStringSync('half');
    File(p.join(env.exportDir, 'own_notes.xlsx')).writeAsStringSync('mine');

    final report = await _service(env).recover();
    expect(report.removedTemps, 1);
    expect(env.exported(), ['own_notes.xlsx']);
  });

  test('final runs and their files are never touched', () async {
    final env = await exportEnv();
    final flow = env.flow();
    final file = await writeDefaultDraft(env, flow);
    await flow.approve(env.checked, file);

    final report = await _service(env).recover();
    expect(report.hasNotice, isFalse);
    expect(report.quarantinedDates, isEmpty);
    expect(env.exported(), ['Reytinq_2026-12-02.xlsx']);
    expect((await env.run()).status, RunStatus.finalized);
  });

  test('a second recovery finds nothing left to do', () async {
    final env = await exportEnv();
    await writeDefaultDraft(env, env.flow());
    await _service(env).recover();
    final again = await _service(env).recover();
    expect(again.hasNotice, isFalse);
    expect(again.removedFiles, isEmpty);
  });

  test('app startup runs recovery and passes the report on', () async {
    final dir = Directory.systemTemp.createTempSync('finsoft_recover_');
    addTearDown(() {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });
    final first =
        (await AppStartup(dataDir: dir.path, seedMockRoster: true).run()
                as Ok<StartedApp, StartupFailure>)
            .value;
    expect(first.recovery.hasNotice, isFalse);
    final exportDir = first.folders.exportDir;
    expect(Directory(exportDir).existsSync(), isTrue);
    File(p.join(exportDir, 'x.xlsx.tmp')).writeAsStringSync('half');
    await first.db.close();

    final second =
        (await AppStartup(dataDir: dir.path, seedMockRoster: true).run()
                as Ok<StartedApp, StartupFailure>)
            .value;
    addTearDown(second.db.close);
    expect(second.recovery.removedTemps, 1);
    expect(File(p.join(exportDir, 'x.xlsx.tmp')).existsSync(), isFalse);
  });
}
