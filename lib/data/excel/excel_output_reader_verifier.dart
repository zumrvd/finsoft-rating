import 'package:rating_core/rating_core.dart';

import 'export_workbook.dart';
import 'xlsx_container_inspector.dart';
import 'xlsx_workbook_reader.dart';

/// Checks a written workbook against what was meant to be written; returns
/// `null` when it matches, otherwise a machine-readable mismatch code (sheet
/// index and cell reference only, never cell content).
typedef ExportVerifier = String? Function(String path, ExportWorkbook expected);

/// Reads the file at [path] back through the same safety checks and parsers
/// used for imports (D-033, D-034) and verifies, in order:
/// 1. the container passes every gate check;
/// 2. no part contains a formula element `<f>` (in any namespace);
/// 3. sheet names and order are exact and every sheet is visible;
/// 4. every cell matches [expected] exactly: type, text or number, and style;
///    and nothing else is present;
/// 5. independently of the cell model, each ranked row reads back as
///    `(rank, name, approved count, total)` and the total row holds the grand
///    total, with amounts re-parsed by core `MoneyParser` into minor units.
String? verifyExportedWorkbook(String path, ExportWorkbook expected) {
  final read = readVerifiedXlsxParts(
    path,
    const ExcelGateConfig(),
    (name) => name.endsWith('.xml') || name.endsWith('.rels'),
  );
  final gateCode = read.code;
  if (gateCode != null) return 'unreadable_${gateCode.name}';
  final parts = read.parts;
  try {
    for (final MapEntry(:key, :value) in parts.entries) {
      if (key.endsWith('.xml') && xmlPartContainsFormula(value)) {
        return 'formula_present';
      }
    }
    final info = readWorkbookInfo(parts);
    if (info.sheets.length != expected.sheets.length) return 'sheet_count';
    final shared = info.sharedStringsPart == null
        ? const <String>[]
        : readSharedStrings(
            parts[info.sharedStringsPart] ??
                (throw const XlsxReadError('missing_shared_strings')),
          );
    final read = <XlsxSheetData>[];
    for (var i = 0; i < expected.sheets.length; i++) {
      final actual = info.sheets[i];
      if (actual.name != expected.sheets[i].name) return 'sheet_name:$i';
      if (!actual.visible) return 'sheet_hidden:$i';
      final bytes = parts[actual.partName];
      if (bytes == null) return 'sheet_part:$i';
      final data = readSheet(bytes, shared);
      if (data.hiddenRows.isNotEmpty || data.hiddenColumns.isNotEmpty) {
        return 'hidden_structure:$i';
      }
      final mismatch = _compareCells(i, expected.sheets[i], data);
      if (mismatch != null) return mismatch;
      read.add(data);
    }
    return _checkRanking(expected, read.first);
  } on XlsxReadError catch (e) {
    return 'unreadable_${e.detail}';
  }
}

String? _compareCells(int index, ExportSheet sheet, XlsxSheetData data) {
  final expectedRows = <int>{};
  for (var r = 0; r < sheet.rows.length; r++) {
    final rowNo = r + 1;
    final want = sheet.rows[r];
    final got = data.rows[rowNo] ?? const <int, XlsxCell>{};
    final wantColumns = <int>{};
    for (var c = 0; c < want.length; c++) {
      final cell = want[c];
      if (cell == null) continue;
      final colNo = c + 1;
      wantColumns.add(colNo);
      final ref = '${columnLetters(colNo)}$rowNo';
      final actual = got[colNo];
      if (actual == null || actual.style != cell.style) {
        return 'cell_mismatch:$index:$ref';
      }
      final same = switch (cell) {
        ExportText(:final text) =>
          actual.type == XlsxCellType.text && actual.value == text,
        ExportNumber(:final value) =>
          actual.type == XlsxCellType.number && actual.value == value,
      };
      if (!same) return 'cell_mismatch:$index:$ref';
    }
    if (got.keys.any((c) => !wantColumns.contains(c))) {
      return 'extra_cell:$index:$rowNo';
    }
    if (wantColumns.isNotEmpty) expectedRows.add(rowNo);
  }
  for (final MapEntry(key: rowNo, value: cells) in data.rows.entries) {
    if (cells.isNotEmpty && !expectedRows.contains(rowNo)) {
      return 'extra_row:$index:$rowNo';
    }
  }
  return null;
}

String? _checkRanking(ExportWorkbook expected, XlsxSheetData sheet) {
  final rows = expected.rankRows;
  var sum = 0;
  for (var k = 0; k < rows.length; k++) {
    final want = rows[k];
    final rowNo = expected.firstRankRow + k;
    final got = sheet.rows[rowNo];
    if (got == null) return 'rank_row_missing:$rowNo';
    if (_int(got[1]) != want.rank) return 'rank_mismatch:$rowNo';
    final name = got[2];
    if (name == null ||
        name.type != XlsxCellType.text ||
        name.value != want.name) {
      return 'name_mismatch:$rowNo';
    }
    if (_int(got[3]) != want.count) return 'count_mismatch:$rowNo';
    if (_minor(got[4]) != want.totalMinor) return 'amount_mismatch:$rowNo';
    sum += want.totalMinor;
  }
  if (sum != expected.grandTotalMinor) return 'grand_total_inconsistent';
  final totalRow = sheet.rows[expected.firstRankRow + rows.length];
  if (totalRow == null || _minor(totalRow[4]) != expected.grandTotalMinor) {
    return 'grand_total_mismatch';
  }
  return null;
}

int? _int(XlsxCell? cell) {
  if (cell == null || cell.type != XlsxCellType.number) return null;
  return RegExp(r'^\d{1,15}$').hasMatch(cell.value)
      ? int.parse(cell.value)
      : null;
}

int? _minor(XlsxCell? cell) {
  if (cell == null || cell.type != XlsxCellType.number) return null;
  return switch (MoneyParser(MoneyFormat.plain).parseText(cell.value)) {
    MoneyParseSuccess(:final value) => value.minorUnits,
    MoneyParseFailure() => null,
  };
}
