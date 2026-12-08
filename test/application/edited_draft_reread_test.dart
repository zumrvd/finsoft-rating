import 'dart:io';

import 'package:finsoft_rating/app/export_labels_l10n.dart';
import 'package:finsoft_rating/app/failure_l10n.dart';
import 'package:finsoft_rating/application/ports/app_failure.dart';
import 'package:finsoft_rating/application/ports/result_exporter.dart';
import 'package:finsoft_rating/application/ports/run_repository.dart';
import 'package:finsoft_rating/application/use_cases/confirm_and_export.dart';
import 'package:finsoft_rating/data/excel/excel_result_exporter.dart';
import 'package:finsoft_rating/data/excel/export_workbook.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';

import '../helpers/export_env.dart';

ExportRequest _request(ExportEnv env, {Map<String, Money>? overrides}) =>
    ExportRequest(
      ranking: env.checked.ranking,
      versionNo: 1,
      sourceSha256: env.checked.context.reading.sha256,
      outputDir: env.exportDir,
      labels: exportLabelsFrom(azL10n),
      amountOverrides: overrides ?? const {},
    );

/// Saves [path] as if the user edited it in Excel: the app's own workbook
/// with [edit] applied to the ranking sheet's rows (row `i` = sheet row
/// `i + 1`; column 1 = rank, 2 = name, 3 = count, 4 = amount).
void _saveEdited(
  ExportEnv env,
  String path,
  void Function(List<List<ExportCell?>> rows) edit, {
  String? sheetName,
}) {
  final model =
      (buildExportWorkbook(_request(env)) as Ok<ExportWorkbook, ExportFailure>)
          .value;
  final first = model.sheets.first;
  final rows = [for (final r in first.rows) List<ExportCell?>.of(r)];
  edit(rows);
  final sheets = [
    ExportSheet(
      name: sheetName ?? first.name,
      rows: rows,
      columnWidths: first.columnWidths,
      frozenRows: first.frozenRows,
    ),
    ...model.sheets.skip(1),
  ];
  File(path).writeAsBytesSync(
    encodeExportWorkbook(
      ExportWorkbook(
        sheets: sheets,
        rankRows: model.rankRows,
        grandTotalMinor: model.grandTotalMinor,
        firstRankRow: model.firstRankRow,
      ),
    ),
  );
}

ExportNumber _money(String v) => ExportNumber(v, ExportStyle.money);

Future<EditedFileFailure> _refused(ExportEnv env, DraftFile file) async {
  final result = await env.flow().rereadDraft(env.checked, file);
  final error = (result as Err<DraftReread?, AppFailure>).error;
  return error as EditedFileFailure;
}

void main() {
  test('an untouched draft file reads as unchanged', () async {
    final env = await exportEnv();
    final file = await writeDefaultDraft(env, env.flow());
    final result = await env.flow().rereadDraft(env.checked, file);
    expect((result as Ok<DraftReread?, AppFailure>).value, isNull);
  });

  test('an amount changed in Excel is read back by name, recorded with the '
      'new hash, and approval writes a fresh verified file with that '
      'amount', () async {
    final env = await exportEnv();
    final flow = env.flow();
    final file = await writeDefaultDraft(env, flow);
    final top = env.checked.ranking.rankedRows.first;
    _saveEdited(env, file.path, (rows) => rows[2][3] = _money('1.5'));

    final result = await flow.rereadDraft(env.checked, file);
    final reread = (result as Ok<DraftReread?, AppFailure>).value!;
    expect(reread.file.edited, isTrue);
    expect(reread.file.path, file.path);
    expect(reread.file.sha256, isNot(file.sha256));
    expect(reread.shown, hasLength(env.checked.ranking.rankedRows.length));
    expect(reread.shown[top.employeeId], Money.fromMinorUnits(150));
    expect(reread.file.amountOverrides, {
      top.employeeId: Money.fromMinorUnits(150),
    });
    for (final r in env.checked.ranking.rankedRows.skip(1)) {
      expect(reread.shown[r.employeeId], r.total);
    }
    expect((await env.run()).outputSha256, reread.file.sha256);
    expect(
      (await env.auditCodes()).where((c) => c == 'draft_output_recorded'),
      hasLength(2),
    );

    final overrides = {top.employeeId: Money.fromMinorUnits(150)};
    final outcome = await flow.approve(
      env.checked,
      reread.file,
      amountOverrides: overrides,
    );
    final done = outcome as ApprovalDone;
    expect(done.file.edited, isFalse);
    expect(env.exported(), [file.fileName], reason: 'edited copy replaced');
    expect(
      await ExcelResultExporter().verifyFile(
        _request(env, overrides: overrides),
        done.file.path,
      ),
      isA<Ok<void, AppFailure>>(),
    );
    expect((await env.run()).status, RunStatus.finalized);
  });

  test('an edited file is always written again before approval, even with '
      'no amount changed (only the app-written file is approved)', () async {
    final env = await exportEnv();
    final flow = env.flow();
    final file = await writeDefaultDraft(env, flow);
    // Rank cell changed only: no amount differs.
    _saveEdited(
      env,
      file.path,
      (rows) => rows[2][0] = const ExportNumber('9', ExportStyle.count),
    );
    final reread =
        ((await flow.rereadDraft(env.checked, file))
                as Ok<DraftReread?, AppFailure>)
            .value!;
    expect(reread.file.amountOverrides, isEmpty);
    final done = await flow.approve(env.checked, reread.file) as ApprovalDone;
    expect(done.file.sha256, isNot(reread.file.sha256));
    expect(
      await ExcelResultExporter().verifyFile(_request(env), done.file.path),
      isA<Ok<void, AppFailure>>(),
    );
  });

  test('rows sorted in Excel are matched by name', () async {
    final env = await exportEnv();
    final file = await writeDefaultDraft(env, env.flow());
    final rows = env.checked.ranking.rankedRows;
    _saveEdited(env, file.path, (r) {
      final a = r[2];
      r[2] = r[3];
      r[3] = a;
    });
    final reread =
        ((await env.flow().rereadDraft(env.checked, file))
                as Ok<DraftReread?, AppFailure>)
            .value!;
    expect(reread.file.amountOverrides, isEmpty);
    expect(reread.shown[rows[0].employeeId], rows[0].total);
    expect(reread.shown[rows[1].employeeId], rows[1].total);
  });

  test('a changed name is refused with its cell and nothing is '
      'recorded', () async {
    final env = await exportEnv();
    final file = await writeDefaultDraft(env, env.flow());
    _saveEdited(
      env,
      file.path,
      (rows) => rows[4][1] = const ExportText('naməlum. şəxs'),
    );
    final failure = await _refused(env, file);
    expect(failure.problem, EditedFileProblem.nameChanged);
    expect(failure.cell, 'B5');
    expect((await env.run()).outputSha256, file.sha256);
    expect(
      failureMessage(azL10n, failure),
      azL10n.failureEditedNameChanged('B5'),
    );
  });

  test('a repeated name is refused', () async {
    final env = await exportEnv();
    final file = await writeDefaultDraft(env, env.flow());
    _saveEdited(env, file.path, (rows) => rows[3][1] = rows[2][1]);
    final failure = await _refused(env, file);
    expect(failure.problem, EditedFileProblem.nameRepeated);
    expect(failure.cell, 'B4');
  });

  test('an amount typed as text, a negative amount and three decimals are '
      'refused with the cell', () async {
    for (final (cell, problem) in [
      (const ExportText('100'), EditedFileProblem.amountNotNumber),
      (_money('-5'), EditedFileProblem.amountNegative),
      (_money('1.255'), EditedFileProblem.amountInvalid),
    ]) {
      final env = await exportEnv();
      final file = await writeDefaultDraft(env, env.flow());
      _saveEdited(env, file.path, (rows) => rows[2][3] = cell);
      final failure = await _refused(env, file);
      expect(failure.problem, problem);
      expect(failure.cell, 'D3');
    }
  });

  test('a deleted row (an amount cell left empty) is refused', () async {
    final env = await exportEnv();
    final file = await writeDefaultDraft(env, env.flow());
    _saveEdited(env, file.path, (rows) => rows[2][3] = null);
    expect(
      (await _refused(env, file)).problem,
      EditedFileProblem.amountNotNumber,
    );
  });

  test('a renamed ranking sheet is refused', () async {
    final env = await exportEnv();
    final file = await writeDefaultDraft(env, env.flow());
    _saveEdited(env, file.path, (_) {}, sheetName: 'Vərəq1');
    expect((await _refused(env, file)).problem, EditedFileProblem.sheetMissing);
  });

  test('a file that is no longer a workbook is refused', () async {
    final env = await exportEnv();
    final file = await writeDefaultDraft(env, env.flow());
    File(file.path).writeAsStringSync('not a workbook');
    expect((await _refused(env, file)).problem, EditedFileProblem.unreadable);
  });
}
