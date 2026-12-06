import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';

import 'package:xml/xml.dart' show XmlException;
import 'package:xml/xml_events.dart';

/// A workbook part is missing or malformed. [detail] is a machine code.
final class XlsxReadError implements Exception {
  /// Creates an [XlsxReadError].
  const XlsxReadError(this.detail);

  /// Machine-readable sub-code (never file content).
  final String detail;

  @override
  String toString() => 'XlsxReadError($detail)';
}

/// What a cell holds, from its cached value only.
enum XlsxCellType {
  /// Shared, inline or formula string.
  text,

  /// Number (`<v>` text kept exactly as written).
  number,

  /// Boolean.
  boolean,

  /// Error such as `#N/A`.
  error,

  /// Formula with no cached value (blocking in core; never evaluated).
  uncachedFormula,
}

/// One non-empty cell.
final class XlsxCell {
  /// Creates an [XlsxCell].
  const XlsxCell(this.column, this.type, this.value, {this.style = 0});

  /// 1-based column index.
  final int column;

  /// Cell type.
  final XlsxCellType type;

  /// Cached text (`<v>` for numbers, booleans and errors; empty for an
  /// uncached formula).
  final String value;

  /// Style index (`s` attribute, 0 when absent).
  final int style;
}

/// One sheet entry of `workbook.xml`.
final class XlsxSheetInfo {
  /// Creates an [XlsxSheetInfo].
  const XlsxSheetInfo({
    required this.name,
    required this.visible,
    required this.partName,
    required this.isWorksheet,
  });

  /// Sheet name.
  final String name;

  /// `false` for `hidden` and `veryHidden` sheets.
  final bool visible;

  /// Lowercase zip entry name of the sheet part (`null` if unresolved).
  final String? partName;

  /// Whether the relationship is a worksheet (not a chart sheet).
  final bool isWorksheet;
}

/// Workbook-level facts needed to read one sheet.
final class XlsxWorkbookInfo {
  /// Creates an [XlsxWorkbookInfo].
  const XlsxWorkbookInfo({
    required this.sheets,
    required this.date1904,
    required this.sharedStringsPart,
  });

  /// Sheets in workbook order.
  final List<XlsxSheetInfo> sheets;

  /// Whether serial dates count from 1904-01-01.
  final bool date1904;

  /// Lowercase entry name of the shared strings part, if any.
  final String? sharedStringsPart;
}

/// An inclusive cell range (`mergeCell ref`).
final class XlsxRange {
  /// Creates an [XlsxRange].
  const XlsxRange(
    this.firstRow,
    this.lastRow,
    this.firstColumn,
    this.lastColumn,
  );

  /// First row (1-based).
  final int firstRow;

  /// Last row (1-based).
  final int lastRow;

  /// First column (1-based).
  final int firstColumn;

  /// Last column (1-based).
  final int lastColumn;
}

/// The cells and structure of one worksheet.
final class XlsxSheetData {
  /// Creates an [XlsxSheetData].
  const XlsxSheetData({
    required this.rows,
    required this.hiddenRows,
    required this.hiddenColumns,
    required this.hasAutoFilter,
    required this.merges,
    required this.maxColumn,
  });

  /// Row number -> column index -> cell, both ascending; only non-empty cells.
  final SplayTreeMap<int, SplayTreeMap<int, XlsxCell>> rows;

  /// Row numbers marked hidden.
  final Set<int> hiddenRows;

  /// Column indices marked hidden.
  final Set<int> hiddenColumns;

  /// Whether an `autoFilter` (or `filterMode`) is present.
  final bool hasAutoFilter;

  /// Merged ranges.
  final List<XlsxRange> merges;

  /// Highest column index holding a cell (0 when empty).
  final int maxColumn;
}

const Set<String> _mainNamespaces = {
  'http://schemas.openxmlformats.org/spreadsheetml/2006/main',
  'http://purl.oclc.org/ooxml/spreadsheetml/main',
};

const int _maxRow = 1048576;
const int _maxColumn = 16384;

/// Converts a 1-based column index to letters (`1` -> `A`, `27` -> `AA`).
String columnLetters(int column) {
  var n = column;
  var name = '';
  while (n > 0) {
    final rem = (n - 1) % 26;
    name = String.fromCharCode(65 + rem) + name;
    n = (n - 1) ~/ 26;
  }
  return name;
}

/// Reads `xl/workbook.xml` and its relationships from verified [parts]
/// (lowercase entry names).
XlsxWorkbookInfo readWorkbookInfo(Map<String, Uint8List> parts) {
  final targets = <String, ({String part, String type})>{};
  String? sharedStrings;
  final relsBytes = parts['xl/_rels/workbook.xml.rels'];
  if (relsBytes == null) throw const XlsxReadError('missing_workbook_rels');
  for (final e in _events(relsBytes)) {
    if (e is XmlStartElementEvent && e.localName == 'Relationship') {
      final id = _attr(e, 'Id');
      final target = _attr(e, 'Target');
      final type = _attr(e, 'Type') ?? '';
      if (id == null || target == null) continue;
      if (_attr(e, 'TargetMode') == 'External') continue;
      final part = _resolve('xl', target);
      targets[id] = (part: part, type: type);
      if (type.endsWith('/sharedStrings')) sharedStrings = part;
    }
  }

  final wb = parts['xl/workbook.xml'];
  if (wb == null) throw const XlsxReadError('missing_workbook');
  final sheets = <XlsxSheetInfo>[];
  var date1904 = false;
  for (final e in _events(wb)) {
    if (e is! XmlStartElementEvent || !_isMain(e)) continue;
    if (e.localName == 'workbookPr') {
      final v = _attr(e, 'date1904');
      date1904 = v == '1' || v == 'true';
    } else if (e.localName == 'sheet') {
      final name = _attr(e, 'name');
      final rid = _attr(e, 'id');
      if (name == null || rid == null) {
        throw const XlsxReadError('sheet_entry');
      }
      final state = _attr(e, 'state');
      final target = targets[rid];
      sheets.add(
        XlsxSheetInfo(
          name: name,
          visible: state == null || state == 'visible',
          partName: target?.part,
          isWorksheet: target?.type.endsWith('/worksheet') ?? false,
        ),
      );
    }
  }
  if (sheets.isEmpty) throw const XlsxReadError('no_sheets');
  return XlsxWorkbookInfo(
    sheets: List.unmodifiable(sheets),
    date1904: date1904,
    sharedStringsPart: sharedStrings,
  );
}

/// Reads the shared string table; phonetic runs (`rPh`) are skipped.
List<String> readSharedStrings(Uint8List bytes) {
  final strings = <String>[];
  StringBuffer? current;
  var inT = false;
  var phoneticDepth = 0;
  for (final e in _events(bytes)) {
    if (e is XmlStartElementEvent && _isMain(e)) {
      switch (e.localName) {
        case 'si':
          current = StringBuffer();
          if (e.isSelfClosing) {
            strings.add('');
            current = null;
          }
        case 'rPh':
          if (!e.isSelfClosing) phoneticDepth++;
        case 't':
          inT = !e.isSelfClosing;
      }
    } else if (e is XmlEndElementEvent && _isMainEnd(e)) {
      switch (e.localName) {
        case 'si':
          strings.add(current?.toString() ?? '');
          current = null;
        case 'rPh':
          phoneticDepth--;
        case 't':
          inT = false;
      }
    } else if (inT && phoneticDepth == 0 && current != null) {
      _appendText(e, current);
    }
  }
  return strings;
}

/// Reads one worksheet: cached values only, plus hidden rows and columns,
/// filters and merges. Rows and cells must be in ascending order, so every
/// row number is unique.
XlsxSheetData readSheet(Uint8List bytes, List<String> sharedStrings) {
  final rows = SplayTreeMap<int, SplayTreeMap<int, XlsxCell>>();
  final hiddenRows = <int>{};
  final hiddenColumns = <int>{};
  final merges = <XlsxRange>[];
  var autoFilter = false;
  var zeroHeight = false;
  var maxColumn = 0;

  var inSheetData = false;
  var rowNo = 0;
  SplayTreeMap<int, XlsxCell>? rowCells;
  var lastColumn = 0;

  // Current cell.
  var inCell = false;
  var cellColumn = 0;
  var cellStyle = 0;
  String? cellType;
  var hasFormula = false;
  var hasValue = false;
  final value = StringBuffer();
  final inline = StringBuffer();
  var inV = false;
  var inIs = false;
  var inT = false;
  var phoneticDepth = 0;

  void finishCell() {
    inCell = false;
    final cell = _toCell(
      cellColumn,
      cellType,
      hasFormula: hasFormula,
      hasValue: hasValue,
      value: value.toString(),
      inline: inline.toString(),
      inlineSeen: inIs || inline.isNotEmpty,
      sharedStrings: sharedStrings,
    );
    if (cell != null) {
      rowCells![cellColumn] = cellStyle == 0
          ? cell
          : XlsxCell(cell.column, cell.type, cell.value, style: cellStyle);
      if (cellColumn > maxColumn) maxColumn = cellColumn;
    }
  }

  for (final e in _events(bytes)) {
    if (e is XmlStartElementEvent) {
      if (!_isMain(e)) continue;
      switch (e.localName) {
        case 'sheetPr':
          if (_isTrue(_attr(e, 'filterMode'))) autoFilter = true;
        case 'sheetFormatPr':
          zeroHeight = _isTrue(_attr(e, 'zeroHeight'));
        case 'col':
          if (_isTrue(_attr(e, 'hidden'))) {
            final min = _int(_attr(e, 'min'), 'col_min');
            final max = _int(_attr(e, 'max'), 'col_max');
            if (min < 1 || max < min || max > _maxColumn) {
              throw const XlsxReadError('col_range');
            }
            for (var c = min; c <= max; c++) {
              hiddenColumns.add(c);
            }
          }
        case 'sheetData':
          inSheetData = !e.isSelfClosing;
        case 'row' when inSheetData:
          final r = _attr(e, 'r');
          final next = r == null ? rowNo + 1 : _int(r, 'row_number');
          if (next <= rowNo || next > _maxRow) {
            throw const XlsxReadError('row_order');
          }
          rowNo = next;
          lastColumn = 0;
          final hidden = _attr(e, 'hidden');
          if (_isTrue(hidden) ||
              (zeroHeight && hidden != '0' && hidden != 'false')) {
            hiddenRows.add(rowNo);
          }
          rowCells = SplayTreeMap<int, XlsxCell>();
          rows[rowNo] = rowCells;
        case 'c' when rowCells != null:
          final ref = _attr(e, 'r');
          if (ref == null) {
            cellColumn = lastColumn + 1;
          } else {
            final (col, r) = _parseRef(ref);
            if (r != rowNo) throw const XlsxReadError('cell_row');
            cellColumn = col;
          }
          if (cellColumn <= lastColumn || cellColumn > _maxColumn) {
            throw const XlsxReadError('cell_order');
          }
          lastColumn = cellColumn;
          cellType = _attr(e, 't');
          final style = _attr(e, 's');
          cellStyle = style == null ? 0 : _int(style, 'cell_style');
          hasFormula = false;
          hasValue = false;
          value.clear();
          inline.clear();
          inIs = false;
          phoneticDepth = 0;
          inCell = true;
          if (e.isSelfClosing) finishCell();
        case 'f' when inCell:
          hasFormula = true;
        case 'v' when inCell:
          hasValue = true;
          inV = !e.isSelfClosing;
        case 'is' when inCell:
          inIs = true;
        case 'rPh' when inIs:
          if (!e.isSelfClosing) phoneticDepth++;
        case 't' when inIs:
          inT = !e.isSelfClosing;
        case 'autoFilter':
          autoFilter = true;
        case 'mergeCell':
          final ref = _attr(e, 'ref');
          if (ref != null) merges.add(_parseRange(ref));
      }
    } else if (e is XmlEndElementEvent) {
      if (!_isMainEnd(e)) continue;
      switch (e.localName) {
        case 'sheetData':
          inSheetData = false;
        case 'row':
          rowCells = null;
        case 'c' when inCell:
          finishCell();
        case 'v':
          inV = false;
        case 'rPh':
          if (phoneticDepth > 0) phoneticDepth--;
        case 't':
          inT = false;
      }
    } else if (inCell && inV) {
      _appendText(e, value);
    } else if (inCell && inT && phoneticDepth == 0) {
      _appendText(e, inline);
    }
  }
  return XlsxSheetData(
    rows: rows,
    hiddenRows: hiddenRows,
    hiddenColumns: hiddenColumns,
    hasAutoFilter: autoFilter,
    merges: merges,
    maxColumn: maxColumn,
  );
}

/// Whether [bytes] (one XML part) contains any formula element `<f>`, cached
/// or not, in any namespace (extension formulas such as `xm:f` included).
bool xmlPartContainsFormula(Uint8List bytes) {
  for (final e in _events(bytes)) {
    if (e is XmlStartElementEvent && e.localName == 'f') {
      return true;
    }
  }
  return false;
}

XlsxCell? _toCell(
  int column,
  String? type, {
  required bool hasFormula,
  required bool hasValue,
  required String value,
  required String inline,
  required bool inlineSeen,
  required List<String> sharedStrings,
}) {
  if (type == 'inlineStr') {
    if (inlineSeen) return XlsxCell(column, XlsxCellType.text, inline);
    if (hasFormula && !hasValue) {
      return XlsxCell(column, XlsxCellType.uncachedFormula, '');
    }
    return hasValue ? XlsxCell(column, XlsxCellType.text, value) : null;
  }
  if (hasFormula && (!hasValue || value.isEmpty)) {
    return XlsxCell(column, XlsxCellType.uncachedFormula, '');
  }
  if (!hasValue) return null;
  switch (type) {
    case 's':
      final index = int.tryParse(value.trim());
      if (index == null || index < 0 || index >= sharedStrings.length) {
        throw const XlsxReadError('shared_string_index');
      }
      return XlsxCell(column, XlsxCellType.text, sharedStrings[index]);
    case 'str':
    case 'd':
      return XlsxCell(column, XlsxCellType.text, value);
    case 'b':
      return XlsxCell(column, XlsxCellType.boolean, value);
    case 'e':
      return XlsxCell(column, XlsxCellType.error, value);
    case null:
    case 'n':
      if (value.isEmpty) return null;
      return XlsxCell(column, XlsxCellType.number, value.trim());
    default:
      throw const XlsxReadError('cell_type');
  }
}

Iterable<XmlEvent> _events(Uint8List bytes) sync* {
  final String text;
  try {
    text = utf8.decode(bytes);
  } on FormatException {
    throw const XlsxReadError('xml_encoding');
  }
  final body = text.startsWith('﻿') ? text.substring(1) : text;
  try {
    for (final e in parseEvents(
      body,
      withNamespace: true,
      validateNesting: true,
      validateDocument: true,
    )) {
      // No DTDs at all: no entity expansion, no external references.
      if (e is XmlDoctypeEvent) throw const XlsxReadError('doctype');
      yield e;
    }
  } on XmlException {
    throw const XlsxReadError('xml_syntax');
  }
}

bool _isMain(XmlStartElementEvent e) =>
    e.namespaceUri == null || _mainNamespaces.contains(e.namespaceUri);

bool _isMainEnd(XmlEndElementEvent e) =>
    e.namespaceUri == null || _mainNamespaces.contains(e.namespaceUri);

void _appendText(XmlEvent e, StringBuffer into) {
  if (e is XmlTextEvent) {
    into.write(e.value);
  } else if (e is XmlCDATAEvent) {
    into.write(e.value);
  }
}

String? _attr(XmlStartElementEvent e, String localName) {
  for (final a in e.attributes) {
    if (a.localName == localName) return a.value;
  }
  return null;
}

bool _isTrue(String? v) => v == '1' || v == 'true';

int _int(String? v, String detail) {
  final n = v == null ? null : int.tryParse(v);
  if (n == null) throw XlsxReadError(detail);
  return n;
}

final RegExp _refPattern = RegExp(r'^\$?([A-Z]{1,3})\$?([0-9]{1,7})$');

(int, int) _parseRef(String ref) {
  final m = _refPattern.firstMatch(ref);
  if (m == null) throw const XlsxReadError('cell_ref');
  var col = 0;
  for (final unit in m.group(1)!.codeUnits) {
    col = col * 26 + (unit - 64);
  }
  final row = int.parse(m.group(2)!);
  if (col > _maxColumn || row < 1 || row > _maxRow) {
    throw const XlsxReadError('cell_ref');
  }
  return (col, row);
}

XlsxRange _parseRange(String ref) {
  final parts = ref.split(':');
  if (parts.length > 2) throw const XlsxReadError('merge_ref');
  final (c1, r1) = _parseRef(parts.first);
  final (c2, r2) = _parseRef(parts.last);
  return XlsxRange(
    r1 < r2 ? r1 : r2,
    r1 < r2 ? r2 : r1,
    c1 < c2 ? c1 : c2,
    c1 < c2 ? c2 : c1,
  );
}

/// Resolves a relationship [target] against the folder [base] into a
/// lowercase entry name; `..` may not leave the package.
String _resolve(String base, String target) {
  final segments = target.startsWith('/')
      ? <String>[]
      : base.split('/').where((s) => s.isNotEmpty).toList();
  for (final s in target.split('/')) {
    if (s.isEmpty || s == '.') continue;
    if (s == '..') {
      if (segments.isEmpty) throw const XlsxReadError('relationship_target');
      segments.removeLast();
    } else {
      segments.add(s);
    }
  }
  return segments.join('/').toLowerCase();
}
