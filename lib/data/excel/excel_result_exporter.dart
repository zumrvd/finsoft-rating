import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' show BytesBuilder;

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:rating_core/rating_core.dart';

import '../../application/ports/app_failure.dart';
import '../../application/ports/result_exporter.dart';
import '../isolates/killable_isolate.dart';
import 'edited_draft_reader.dart';
import 'excel_output_reader_verifier.dart';
import 'export_workbook.dart';
import 'xlsx_container_inspector.dart' show ExcelGateConfig;

/// The A-004 name for [runDate] and [versionNo] in [outputDir]:
/// `<prefix>_YYYY-MM-DD.xlsx` (v1) or `<prefix>_YYYY-MM-DD_vN.xlsx`, then
/// `_2`, `_3`… appended while that name is taken. Never an existing path.
/// [prefix] is `ExportLabels.fileNamePrefix` (`Reytinq` in `app_az.arb`).
/// A user-chosen [baseName] (A-025) replaces the A-004 base.
String resolveNonOverwritingPath(
  String outputDir,
  String prefix,
  LocalDate runDate,
  int versionNo, {
  String? baseName,
}) {
  final base =
      baseName ??
      '${prefix}_${runDate.toIsoString()}'
          '${versionNo > 1 ? '_v$versionNo' : ''}';
  bool taken(String path) =>
      FileSystemEntity.typeSync(path, followLinks: false) !=
      FileSystemEntityType.notFound;
  var candidate = p.join(outputDir, '$base.xlsx');
  for (var k = 2; taken(candidate); k++) {
    candidate = p.join(outputDir, '${base}_$k.xlsx');
  }
  return candidate;
}

final RegExp _sha256Hex = RegExp(r'^[0-9a-f]{64}$');
final RegExp _badSheetChars = RegExp(r'[\[\]:*?/\\]');
// Characters Windows refuses in a file name, plus `.` (so the prefix can
// never form a relative path part).
final RegExp _badFileNameChars = RegExp(r'[<>:"/\\|?*.]');
// A user file name (A-025) may hold `.` but nothing Windows refuses.
final RegExp _badBaseNameChars = RegExp(r'[<>:"/\\|?*\u0000-\u001F]');
final RegExp _badXmlChars = RegExp(
  '[\u0000-\u0008\u000B\u000C\u000E-\u001F￾￿]',
);

/// Builds the logical workbook (D-035) for [request], or refuses it. The
/// same model is written by [encodeExportWorkbook] and checked by the
/// verifier.
Result<ExportWorkbook, ExportFailure> buildExportWorkbook(
  ExportRequest request,
) {
  if (request.versionNo < 1) {
    return _fail(ExportFailureCode.invalidInput, 'version');
  }
  if (!_sha256Hex.hasMatch(request.sourceSha256)) {
    return _fail(ExportFailureCode.invalidInput, 'source_sha256');
  }
  if (request.outputDir.trim().isEmpty) {
    return _fail(ExportFailureCode.invalidInput, 'output_dir');
  }
  final labels = request.labels;
  final labelProblem = _labelProblem(labels, request.includeCheckSheet);
  if (labelProblem != null) {
    return _fail(ExportFailureCode.invalidLabels, labelProblem);
  }
  final ranking = request.ranking;
  final runDate = ranking.runDate;
  final report = ranking.reconciliation;
  if (!ranking.canExport || runDate == null || report == null) {
    return _fail(ExportFailureCode.notExportable, 'can_export');
  }
  final grand = Money.sum(ranking.rankedRows.map((r) => r.total));
  if (grand != report.moneyAccounting.rankingTotalSum) {
    return _fail(ExportFailureCode.notExportable, 'total_disagrees');
  }
  final ids = {for (final r in ranking.rankedRows) r.employeeId};
  for (final MapEntry(:key, :value) in request.amountOverrides.entries) {
    if (!ids.contains(key) || value.isNegative) {
      return _fail(ExportFailureCode.invalidInput, 'amount_override');
    }
  }
  final base = request.baseName;
  if (base != null &&
      (base.isEmpty ||
          base.length > 120 ||
          base != base.trim() ||
          base.endsWith('.') ||
          _badBaseNameChars.hasMatch(base))) {
    return _fail(ExportFailureCode.invalidInput, 'base_name');
  }
  Money shown(RankedEmployeeRow r) =>
      request.amountOverrides[r.employeeId] ?? r.total;
  final shownGrand = Money.sum(ranking.rankedRows.map(shown));
  for (final text in [
    for (final r in ranking.rankedRows) r.displayName,
    for (final n in request.notes) ...[n.title, n.reason],
    ...ranking.statusExclusionCounts.keys,
  ]) {
    if (_badXmlChars.hasMatch(text)) {
      return _fail(ExportFailureCode.invalidInput, 'control_character');
    }
  }

  const firstRankRow = 3;
  final counts = ranking.rankedRows.fold<int>(
    0,
    (sum, r) => sum + r.approvedRowCount,
  );
  final ratingRows = <List<ExportCell?>>[
    [
      ExportText(labels.title, ExportStyle.boldText),
      null,
      ExportText(labels.dateLabel, ExportStyle.boldText),
      ExportText(sheetDateText(runDate)),
    ],
    [
      ExportText(labels.colRank, ExportStyle.boldText),
      ExportText(labels.colEmployee, ExportStyle.boldText),
      ExportText(labels.colSalesCount, ExportStyle.boldText),
      ExportText(labels.colAmount, ExportStyle.boldText),
    ],
    for (final r in ranking.rankedRows)
      [
        ExportNumber('${r.rank}', ExportStyle.count),
        ExportText(_text(r.displayName)),
        ExportNumber('${r.approvedRowCount}', ExportStyle.count),
        ExportNumber(shown(r).toCanonicalString(), ExportStyle.money),
      ],
    [
      ExportText(labels.totalLabel, ExportStyle.boldText),
      null,
      ExportNumber('$counts', ExportStyle.boldCount),
      ExportNumber(shownGrand.toCanonicalString(), ExportStyle.boldMoney),
    ],
  ];
  final sheets = <ExportSheet>[
    ExportSheet(
      name: labels.ratingSheetName,
      rows: ratingRows,
      // The title row is left out so it does not widen the rank column.
      columnWidths: _widths(ratingRows.skip(1)),
      frozenRows: 2,
    ),
  ];

  if (request.includeCheckSheet) {
    final rows = report.rowAccounting;
    List<ExportCell?> countRow(String label, int value) => [
      ExportText(label),
      ExportNumber('$value', ExportStyle.count),
    ];
    final statuses = ranking.statusExclusionCounts.keys.toList()..sort();
    final checkRows = <List<ExportCell?>>[
      [
        ExportText(labels.checkMetricHeader, ExportStyle.boldText),
        ExportText(labels.checkValueHeader, ExportStyle.boldText),
      ],
      [ExportText(labels.checkRunDate), ExportText(sheetDateText(runDate))],
      countRow(labels.checkRunVersion, request.versionNo),
      countRow(labels.checkRowsRead, rows.rowsRead),
      countRow(labels.checkApproved, rows.approvedCount),
      countRow(labels.checkExcludedStatus, rows.excludedStatusCount),
      countRow(labels.checkExcludedDate, rows.excludedDateCount),
      countRow(labels.checkExcludedUser, rows.userExcludedCount),
      countRow(labels.checkBlank, rows.blankCount),
      countRow(labels.checkRejected, rows.rejectedCount),
      countRow(labels.checkTotalRows, rows.totalRowCount),
      [
        ExportText(labels.checkGrandTotal),
        ExportNumber(grand.toCanonicalString(), ExportStyle.money),
      ],
      [
        ExportText(labels.checkUserExcludedAmount),
        ExportNumber(
          report.moneyAccounting.userExcludedSum.toCanonicalString(),
          ExportStyle.money,
        ),
      ],
      [ExportText(labels.checkSourceSha256), ExportText(request.sourceSha256)],
      if (statuses.isNotEmpty) ...[
        [],
        [ExportText(labels.checkStatusBreakdown, ExportStyle.boldText)],
        for (final s in statuses)
          countRow(_text(s), ranking.statusExclusionCounts[s]!),
      ],
      if (request.notes.isNotEmpty) ...[
        [],
        [ExportText(labels.checkNotes, ExportStyle.boldText)],
        for (final n in request.notes)
          [ExportText(_text(n.title)), ExportText(_text(n.reason))],
      ],
    ];
    sheets.add(
      ExportSheet(
        name: labels.checkSheetName,
        rows: checkRows,
        columnWidths: _widths(checkRows),
        frozenRows: 1,
      ),
    );
  }

  return Ok(
    ExportWorkbook(
      sheets: List.unmodifiable(sheets),
      rankRows: [
        for (final r in ranking.rankedRows)
          ExportRankRow(
            r.rank,
            _text(r.displayName),
            shown(r).minorUnits,
            r.approvedRowCount,
          ),
      ],
      grandTotalMinor: shownGrand.minorUnits,
      firstRankRow: firstRankRow,
    ),
  );
}

/// Line ends normalized as XML readers do, so text reads back exactly.
String _text(String s) => s.replaceAll('\r\n', '\n').replaceAll('\r', '\n');

String? _labelProblem(ExportLabels labels, bool includeCheckSheet) {
  for (final label in labels.all) {
    if (label.trim().isEmpty) return 'blank_label';
    if (_badXmlChars.hasMatch(label)) return 'control_character';
  }
  final names = [
    labels.ratingSheetName,
    if (includeCheckSheet) labels.checkSheetName,
  ];
  for (final name in names) {
    if (name.length > 31 ||
        _badSheetChars.hasMatch(name) ||
        name.startsWith("'") ||
        name.endsWith("'")) {
      return 'sheet_name';
    }
  }
  if (names.map((n) => n.toLowerCase()).toSet().length != names.length) {
    return 'sheet_name_repeated';
  }
  final prefix = labels.fileNamePrefix;
  if (prefix.length > 64 ||
      prefix != prefix.trim() ||
      _badFileNameChars.hasMatch(prefix)) {
    return 'file_name_prefix';
  }
  return null;
}

List<int> _widths(Iterable<List<ExportCell?>> rows) {
  final widths = <int>[];
  for (final row in rows) {
    for (var c = 0; c < row.length; c++) {
      final cell = row[c];
      if (cell == null) continue;
      final length = switch (cell) {
        ExportText(:final text) =>
          text
              .split('\n')
              .map((l) => l.runes.length)
              .fold(0, (a, b) => a > b ? a : b),
        ExportNumber(:final value, :final style) => _displayLength(
          value,
          style,
        ),
      };
      while (widths.length <= c) {
        widths.add(0);
      }
      if (length > widths[c]) widths[c] = length;
    }
  }
  return [for (final w in widths) (w + 2).clamp(6, 60)];
}

/// Length of [value] as Excel shows it (`#,##0.00` adds group separators).
int _displayLength(String value, int style) {
  if (style != ExportStyle.money && style != ExportStyle.boldMoney) {
    return value.length;
  }
  final negative = value.startsWith('-');
  final whole = value.replaceFirst('-', '').split('.').first;
  final groups = (whole.length - 1) ~/ 3;
  return (negative ? 1 : 0) + whole.length + groups + 3;
}

Err<ExportWorkbook, ExportFailure> _fail(ExportFailureCode code, String d) =>
    Err(ExportFailure(code: code, detailCode: d));

// ---------------------------------------------------------------------------
// OOXML writing (values only: inline strings and numbers, no <f> anywhere).

const String _xmlHead =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n';
const String _nsMain =
    'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
const String _nsRel =
    'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
const String _nsPkgRel =
    'http://schemas.openxmlformats.org/package/2006/relationships';

/// Serializes [workbook] into `.xlsx` bytes: a stored (uncompressed) zip
/// with fixed 1980-01-01 timestamps, so equal input gives equal bytes.
List<int> encodeExportWorkbook(ExportWorkbook workbook) {
  final n = workbook.sheets.length;
  final ct = StringBuffer(_xmlHead)
    ..write(
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
      '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>',
    );
  for (var i = 1; i <= n; i++) {
    ct.write(
      '<Override PartName="/xl/worksheets/sheet$i.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>',
    );
  }
  ct.write('</Types>');

  final wb = StringBuffer(_xmlHead)
    ..write(
      '<workbook xmlns="$_nsMain" xmlns:r="$_nsRel">'
      '<bookViews><workbookView activeTab="0"/></bookViews><sheets>',
    );
  final rels = StringBuffer(_xmlHead)
    ..write('<Relationships xmlns="$_nsPkgRel">');
  for (var i = 1; i <= n; i++) {
    wb.write(
      '<sheet name="${_esc(workbook.sheets[i - 1].name)}" sheetId="$i" r:id="rId$i"/>',
    );
    rels.write(
      '<Relationship Id="rId$i" Type="$_nsRel/worksheet" Target="worksheets/sheet$i.xml"/>',
    );
  }
  wb.write('</sheets></workbook>');
  rels
    ..write(
      '<Relationship Id="rId${n + 1}" Type="$_nsRel/styles" Target="styles.xml"/>',
    )
    ..write('</Relationships>');

  return _storedZip(<String, String>{
    '[Content_Types].xml': ct.toString(),
    '_rels/.rels':
        '$_xmlHead<Relationships xmlns="$_nsPkgRel">'
        '<Relationship Id="rId1" Type="$_nsRel/officeDocument" Target="xl/workbook.xml"/>'
        '</Relationships>',
    'xl/workbook.xml': wb.toString(),
    'xl/_rels/workbook.xml.rels': rels.toString(),
    'xl/styles.xml': _stylesXml,
    for (var i = 0; i < n; i++)
      'xl/worksheets/sheet${i + 1}.xml': _sheetXml(
        workbook.sheets[i],
        selected: i == 0,
      ),
  });
}

String _sheetXml(ExportSheet sheet, {required bool selected}) {
  final maxCol = sheet.rows.fold<int>(0, (m, r) => r.length > m ? r.length : m);
  final lastRef = '${_column(maxCol < 1 ? 1 : maxCol)}${sheet.rows.length}';
  final top = sheet.frozenRows + 1;
  final b = StringBuffer(_xmlHead)
    ..write(
      '<worksheet xmlns="$_nsMain" xmlns:r="$_nsRel">'
      '<sheetPr><pageSetUpPr fitToPage="1"/></sheetPr>'
      '<dimension ref="A1:$lastRef"/>'
      '<sheetViews><sheetView${selected ? ' tabSelected="1"' : ''} workbookViewId="0">',
    );
  if (sheet.frozenRows > 0) {
    b.write(
      '<pane ySplit="${sheet.frozenRows}" topLeftCell="A$top" '
      'activePane="bottomLeft" state="frozen"/>'
      '<selection pane="bottomLeft" activeCell="A$top" sqref="A$top"/>',
    );
  }
  b.write(
    '</sheetView></sheetViews><sheetFormatPr defaultRowHeight="15"/><cols>',
  );
  for (var c = 0; c < sheet.columnWidths.length; c++) {
    b.write(
      '<col min="${c + 1}" max="${c + 1}" width="${sheet.columnWidths[c]}" customWidth="1"/>',
    );
  }
  b.write('</cols><sheetData>');
  for (var r = 0; r < sheet.rows.length; r++) {
    final cells = sheet.rows[r];
    if (cells.every((c) => c == null)) continue;
    final rowNo = r + 1;
    b.write('<row r="$rowNo">');
    for (var c = 0; c < cells.length; c++) {
      final cell = cells[c];
      if (cell == null) continue;
      final ref = '${_column(c + 1)}$rowNo';
      final style = cell.style == 0 ? '' : ' s="${cell.style}"';
      switch (cell) {
        case ExportText(:final text):
          final preserve = text.trim() != text || text.contains('\n')
              ? ' xml:space="preserve"'
              : '';
          b.write(
            '<c r="$ref"$style t="inlineStr"><is><t$preserve>${_esc(text)}</t></is></c>',
          );
        case ExportNumber(:final value):
          b.write('<c r="$ref"$style><v>$value</v></c>');
      }
    }
    b.write('</row>');
  }
  b.write(
    '</sheetData>'
    '<pageMargins left="0.7" right="0.7" top="0.75" bottom="0.75" header="0.3" footer="0.3"/>'
    '<pageSetup paperSize="9" orientation="portrait" fitToWidth="1" fitToHeight="0"/>'
    '</worksheet>',
  );
  return b.toString();
}

/// Styles by [ExportStyle] index: 0 text, 1 bold text, 2 count `0` (built-in
/// format 1), 3 money `#,##0.00` (built-in format 4), 4 bold count, 5 bold
/// money.
const String _stylesXml =
    '$_xmlHead<styleSheet xmlns="$_nsMain">'
    '<fonts count="2">'
    '<font><sz val="11"/><name val="Calibri"/><family val="2"/></font>'
    '<font><b/><sz val="11"/><name val="Calibri"/><family val="2"/></font>'
    '</fonts>'
    '<fills count="2"><fill><patternFill patternType="none"/></fill>'
    '<fill><patternFill patternType="gray125"/></fill></fills>'
    '<borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>'
    '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
    '<cellXfs count="6">'
    '<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
    '<xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/>'
    '<xf numFmtId="1" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>'
    '<xf numFmtId="4" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>'
    '<xf numFmtId="1" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1" applyNumberFormat="1"/>'
    '<xf numFmtId="4" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1" applyNumberFormat="1"/>'
    '</cellXfs>'
    '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>'
    '</styleSheet>';

String _column(int column) {
  var n = column;
  var name = '';
  while (n > 0) {
    final rem = (n - 1) % 26;
    name = String.fromCharCode(65 + rem) + name;
    n = (n - 1) ~/ 26;
  }
  return name;
}

String _esc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

List<int> _storedZip(Map<String, String> files) {
  final out = BytesBuilder();
  final central = BytesBuilder();
  void u16(BytesBuilder b, int v) => b.add([v & 0xFF, (v >> 8) & 0xFF]);
  void u32(BytesBuilder b, int v) {
    u16(b, v & 0xFFFF);
    u16(b, (v >> 16) & 0xFFFF);
  }

  // DOS date 1980-01-01 (0x0021), time 00:00; flag 0x0800 = UTF-8 names.
  for (final MapEntry(:key, :value) in files.entries) {
    final name = utf8.encode(key);
    final data = utf8.encode(value);
    final crc = _crc32(data);
    final offset = out.length;
    u32(out, 0x04034b50);
    for (final v in [20, 0x0800, 0, 0, 0x21]) {
      u16(out, v);
    }
    u32(out, crc);
    u32(out, data.length);
    u32(out, data.length);
    u16(out, name.length);
    u16(out, 0);
    out
      ..add(name)
      ..add(data);
    u32(central, 0x02014b50);
    for (final v in [20, 20, 0x0800, 0, 0, 0x21]) {
      u16(central, v);
    }
    u32(central, crc);
    u32(central, data.length);
    u32(central, data.length);
    for (final v in [name.length, 0, 0, 0, 0]) {
      u16(central, v);
    }
    u32(central, 0);
    u32(central, offset);
    central.add(name);
  }
  final cdOffset = out.length;
  final cd = central.takeBytes();
  out.add(cd);
  u32(out, 0x06054b50);
  for (final v in [0, 0, files.length, files.length]) {
    u16(out, v);
  }
  u32(out, cd.length);
  u32(out, cdOffset);
  u16(out, 0);
  return out.takeBytes();
}

final List<int> _crcTable = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
  }
  return c;
}, growable: false);

int _crc32(List<int> data) {
  var c = 0xFFFFFFFF;
  for (final byte in data) {
    c = _crcTable[(c ^ byte) & 0xFF] ^ (c >> 8);
  }
  return c ^ 0xFFFFFFFF;
}

// ---------------------------------------------------------------------------

/// [ResultExporter] writing `.xlsx` (D-035): build the model, write it to
/// `<final name>.tmp` in the output folder, read it back with [ExportVerifier],
/// hash the bytes on disk, then rename to a name that is still free. Any
/// failure deletes the temp file, so no partial or unverified file remains.
final class ExcelResultExporter implements ResultExporter {
  /// Creates an [ExcelResultExporter]; [verifier] is replaceable for tests.
  ExcelResultExporter({ExportVerifier verifier = verifyExportedWorkbook})
    // A named parameter cannot be private, so no initializing formal here.
    // ignore: prefer_initializing_formals
    : _verifier = verifier;

  final ExportVerifier _verifier;

  @override
  Future<Result<ExportResult, AppFailure>> export(ExportRequest request) async {
    final ExportWorkbook model;
    switch (buildExportWorkbook(request)) {
      case Ok(:final value):
        model = value;
      case Err(:final error):
        return Err(error);
    }
    if (!Directory(request.outputDir).existsSync()) {
      return const Err(
        ExportFailure(
          code: ExportFailureCode.outputDirMissing,
          detailCode: 'output_dir',
        ),
      );
    }
    final runDate = request.ranking.runDate!;
    final bytes = encodeExportWorkbook(model);
    final target = resolveNonOverwritingPath(
      request.outputDir,
      request.labels.fileNamePrefix,
      runDate,
      request.versionNo,
      baseName: request.baseName,
    );
    // Same folder as the target, so the final rename stays on one volume.
    final tmp = File('$target.tmp');
    try {
      await tmp.writeAsBytes(bytes, flush: true);
    } on FileSystemException catch (e) {
      await _deleteQuietly(tmp);
      return Err(
        ExportFailure(
          code: ExportFailureCode.writeFailed,
          detailCode: _fsCode(e),
          cause: e,
        ),
      );
    }

    String? mismatch;
    try {
      mismatch = _verifier(tmp.path, model);
    } on Object catch (e) {
      // A verifier crash is a failed verification (fail closed).
      mismatch = 'verifier_error_${e.runtimeType}';
    }
    if (mismatch != null) {
      await _deleteQuietly(tmp);
      return Err(
        ExportFailure(
          code: ExportFailureCode.roundTripMismatch,
          detailCode: mismatch,
        ),
      );
    }

    final List<int> written;
    try {
      written = await tmp.readAsBytes();
    } on FileSystemException catch (e) {
      await _deleteQuietly(tmp);
      return Err(
        ExportFailure(
          code: ExportFailureCode.writeFailed,
          detailCode: _fsCode(e),
          cause: e,
        ),
      );
    }
    final digest = sha256.convert(written).toString();
    // Re-resolved just before the rename: if the name was taken meanwhile,
    // the next free one is used. The app is the only writer of its output
    // names, so check-then-rename does not race.
    final finalPath = resolveNonOverwritingPath(
      request.outputDir,
      request.labels.fileNamePrefix,
      runDate,
      request.versionNo,
      baseName: request.baseName,
    );
    try {
      await tmp.rename(finalPath);
    } on FileSystemException catch (e) {
      await _deleteQuietly(tmp);
      return Err(
        ExportFailure(
          code: ExportFailureCode.renameFailed,
          detailCode: _fsCode(e),
          cause: e,
        ),
      );
    }
    return Ok(
      ExportResult(
        path: finalPath,
        fileName: p.basename(finalPath),
        sha256: digest,
        byteSize: written.length,
      ),
    );
  }

  @override
  Future<Result<void, AppFailure>> verifyFile(
    ExportRequest request,
    String path,
  ) async {
    final ExportWorkbook model;
    switch (buildExportWorkbook(request)) {
      case Ok(:final value):
        model = value;
      case Err(:final error):
        return Err(error);
    }
    String? mismatch;
    try {
      mismatch = _verifier(path, model);
    } on Object catch (e) {
      mismatch = 'verifier_error_${e.runtimeType}';
    }
    if (mismatch != null) {
      return Err(
        ExportFailure(
          code: ExportFailureCode.fileMismatch,
          detailCode: mismatch,
        ),
      );
    }
    return const Ok(null);
  }

  @override
  Future<Result<Map<String, Money>, AppFailure>> readShownTotals(
    ExportRequest request,
    String path,
  ) async {
    final ExportWorkbook model;
    switch (buildExportWorkbook(request)) {
      case Ok(:final value):
        model = value;
      case Err(:final error):
        return Err(error);
    }
    final idByName = {
      for (final r in request.ranking.rankedRows) r.displayName: r.employeeId,
    };
    final sheetName = model.sheets.first.name;
    final firstRow = model.firstRankRow;
    final names = [for (final r in model.rankRows) r.name];
    final outcome = await runInKillableIsolate(
      () => readEditedAmounts(path, sheetName, firstRow, names),
      timeout: const ExcelGateConfig().timeout,
    );
    switch (outcome) {
      case Err(:final error):
        return Err(
          EditedFileFailure(
            problem: error.code == IsolateRunFailureCode.timeout
                ? EditedFileProblem.timeout
                : EditedFileProblem.unreadable,
            detailCode: error.detailCode,
            cause: error,
          ),
        );
      case Ok(value: EditedAmounts(:final code?, :final cell)):
        return Err(
          EditedFileFailure(
            problem: _problem(code),
            cell: cell,
            detailCode: code,
          ),
        );
      case Ok(:final value):
        return Ok({
          for (final MapEntry(:key, value: minor) in value.minorByName.entries)
            idByName[key]!: Money.fromMinorUnits(minor),
        });
    }
  }

  static EditedFileProblem _problem(String code) => switch (code) {
    'sheet_missing' => EditedFileProblem.sheetMissing,
    'name_changed' => EditedFileProblem.nameChanged,
    'name_repeated' => EditedFileProblem.nameRepeated,
    'amount_not_number' => EditedFileProblem.amountNotNumber,
    'amount_negative' => EditedFileProblem.amountNegative,
    'amount_invalid' => EditedFileProblem.amountInvalid,
    _ => EditedFileProblem.unreadable,
  };

  static Future<void> _deleteQuietly(File file) async {
    try {
      if (file.existsSync()) await file.delete();
    } on FileSystemException {
      return; // Best effort; a leftover `.tmp` is never a result file.
    }
  }

  static String _fsCode(FileSystemException e) =>
      'file_system_${e.osError?.errorCode ?? 'unknown'}';
}

/// The run date as shown inside the workbook: `DD.MM.YYYY` text (D-038).
/// File names keep ISO dates (A-004).
String sheetDateText(LocalDate date) =>
    '${date.day.toString().padLeft(2, '0')}.'
    '${date.month.toString().padLeft(2, '0')}.'
    '${date.year.toString().padLeft(4, '0')}';
