import 'dart:typed_data';

import 'package:rating_core/rating_core.dart';

import '../../application/ports/app_failure.dart';
import '../../application/ports/file_store.dart';
import '../../application/ports/parser_profile.dart';
import '../../application/ports/sales_source.dart';
import '../isolates/killable_isolate.dart';
import 'excel_date_parser.dart';
import 'excel_file_gate.dart';
import 'excel_gate_failure.dart';
import 'xlsx_container_inspector.dart';
import 'xlsx_workbook_reader.dart';

/// Everything the worker needs; sendable to an isolate.
final class SalesParseRequest {
  /// Creates a [SalesParseRequest].
  const SalesParseRequest({
    required this.stagedPath,
    required this.sha256,
    required this.profile,
    required this.selectedDate,
    required this.gateConfig,
  });

  /// Staged copy to read.
  final String stagedPath;

  /// SHA-256 of the staged copy (copied into `DayInput.sourceSha256`).
  final String sha256;

  /// Layout profile.
  final ParserProfile profile;

  /// User-selected date, if already chosen.
  final LocalDate? selectedDate;

  /// Zip limits, re-applied when the parts are read.
  final ExcelGateConfig gateConfig;
}

/// Result of [parseSalesWorkbook].
sealed class SalesParseOutcome {
  const SalesParseOutcome();
}

/// The sheet was read.
final class SalesParsed extends SalesParseOutcome {
  /// Creates a [SalesParsed].
  const SalesParsed({
    required this.day,
    required this.sheetName,
    required this.headerRow,
    required this.columnLetters,
  });

  /// Core input.
  final DayInput day;

  /// Sheet that was read.
  final String sheetName;

  /// Header row.
  final int headerRow;

  /// Matched column letters.
  final Map<SalesColumn, String> columnLetters;
}

/// The workbook was refused with [failure].
final class SalesParseRefused extends SalesParseOutcome {
  /// Creates a [SalesParseRefused].
  const SalesParseRefused(this.failure);

  /// Why.
  final AppFailure failure;
}

/// Parses a staged workbook; replaceable for tests.
typedef SalesWorkbookParser =
    SalesParseOutcome Function(SalesParseRequest request);

/// [SalesSource] for `.xlsx` exports (D-034): [ExcelFileGate] (copy-first,
/// SHA-256, container checks), then [parseSalesWorkbook] in a worker isolate
/// that is killed on timeout. Any failure deletes the staged copy.
final class ExcelSalesSource implements SalesSource {
  /// Creates an [ExcelSalesSource]. [parseTimeout] defaults to the gate's
  /// timeout.
  ExcelSalesSource(
    this._files, {
    ExcelGateConfig gateConfig = const ExcelGateConfig(),
    SalesWorkbookParser parser = parseSalesWorkbook,
    Duration? parseTimeout,
  }) : _gateConfig = gateConfig,
       // A named parameter cannot be private, so no initializing formal here.
       // ignore: prefer_initializing_formals
       _parser = parser,
       _parseTimeout = parseTimeout ?? gateConfig.timeout;

  final FileStore _files;
  final ExcelGateConfig _gateConfig;
  final SalesWorkbookParser _parser;
  final Duration _parseTimeout;

  @override
  Future<Result<SalesReading, AppFailure>> readDay({
    required String sourcePath,
    required ParserProfile profile,
    LocalDate? selectedDate,
    required String tempRootDir,
  }) async {
    final staged = await ExcelFileGate(_files).stageAndValidate(
      sourcePath,
      tempRootDir: tempRootDir,
      config: _gateConfig,
    );
    final StagedSpreadsheet copy;
    switch (staged) {
      case Ok(:final value):
        copy = value;
      case Err(:final error):
        return Err(error);
    }

    final request = SalesParseRequest(
      stagedPath: copy.tempCopyPath,
      sha256: copy.sha256,
      profile: profile,
      selectedDate: selectedDate,
      gateConfig: _gateConfig,
    );
    final outcome = await runInKillableIsolate(
      _job(_parser, request),
      timeout: _parseTimeout,
    );
    switch (outcome) {
      case Ok(
        value: SalesParsed(
          :final day,
          :final sheetName,
          :final headerRow,
          :final columnLetters,
        ),
      ):
        return Ok(
          SalesReading(
            day: day,
            stagedPath: copy.tempCopyPath,
            sha256: copy.sha256,
            byteSize: copy.byteSize,
            sheetName: sheetName,
            headerRow: headerRow,
            columnLetters: columnLetters,
          ),
        );
      case Ok(value: SalesParseRefused(:final failure)):
        await _files.deleteTempFile(copy.tempCopyPath);
        return Err(failure);
      case Err(:final error):
        await _files.deleteTempFile(copy.tempCopyPath);
        return Err(
          SalesSourceFailure(
            code: error.code == IsolateRunFailureCode.timeout
                ? SalesSourceFailureCode.readTimeout
                : SalesSourceFailureCode.readFailed,
            detailCode: error.detailCode,
            cause: error,
          ),
        );
    }
  }

  /// Builds the worker closure from sendable values only (not `this`).
  static SalesParseOutcome Function() _job(
    SalesWorkbookParser parser,
    SalesParseRequest request,
  ) =>
      () => parser(request);
}

/// Reads the staged workbook strictly by `request.profile`. Runs inside the
/// worker isolate; never throws for bad input (a crash fails closed in the
/// caller).
SalesParseOutcome parseSalesWorkbook(SalesParseRequest request) {
  final parts = readVerifiedXlsxParts(
    request.stagedPath,
    request.gateConfig,
    (name) => name.endsWith('.xml') || name.endsWith('.rels'),
  );
  final gateCode = parts.code;
  if (gateCode != null) {
    return SalesParseRefused(
      ExcelGateFailure(code: gateCode, detailCode: parts.detailCode),
    );
  }
  try {
    return _SheetParser(request, parts.parts).parse();
  } on XlsxReadError catch (e) {
    return SalesParseRefused(
      SalesSourceFailure(
        code: SalesSourceFailureCode.corruptWorkbook,
        detailCode: e.detail,
      ),
    );
  }
}

/// Longest kept text (runes); longer text is cut here and still fails the
/// core name-length check, so nothing oversized passes unnoticed.
const int _maxTextRunes = 1000;

/// Longest header text kept for the "found headers" display.
const int _maxHeaderRunes = 100;

final RegExp _letterOrDigit = RegExp(r'[\p{L}\p{N}]', unicode: true);

final class _SheetParser {
  _SheetParser(this._request, this._parts);

  final SalesParseRequest _request;
  final Map<String, Uint8List> _parts;

  ParserProfile get _profile => _request.profile;

  SalesParseOutcome parse() {
    final info = readWorkbookInfo(_parts);
    final sheetNames = [for (final s in info.sheets) s.name];

    XlsxSheetInfo? sheet;
    final wanted = _profile.sheetName;
    if (wanted != null) {
      for (final s in info.sheets) {
        if (s.name == wanted) sheet = s;
      }
      if (sheet == null) {
        return _layout(LayoutProblem.sheetNotFound, null, sheetNames);
      }
    } else {
      for (final s in info.sheets) {
        if (s.visible && s.isWorksheet) {
          sheet = s;
          break;
        }
      }
      if (sheet == null) {
        return _layout(LayoutProblem.noVisibleSheet, null, sheetNames);
      }
    }
    if (!sheet.isWorksheet || sheet.partName == null) {
      throw const XlsxReadError('not_a_worksheet');
    }
    final sheetBytes = _parts[sheet.partName];
    if (sheetBytes == null) throw const XlsxReadError('missing_sheet_part');
    final shared = info.sharedStringsPart == null
        ? const <String>[]
        : readSharedStrings(
            _parts[info.sharedStringsPart] ??
                (throw const XlsxReadError('missing_shared_strings')),
          );
    final data = readSheet(sheetBytes, shared);

    // Header search.
    final found = <int, Map<String, String>>{};
    int? bestRow;
    var bestCount = -1;
    Map<SalesColumn, List<int>>? bestMatches;
    int? headerRow;
    Map<SalesColumn, List<int>>? headerMatches;
    for (final MapEntry(key: rowNo, value: cells)
        in data.rows.entries.takeWhile(
          (e) => e.key <= _profile.headerSearchMaxRows,
        )) {
      final shown = <String, String>{};
      for (final cell in cells.values) {
        final text = _displayText(cell);
        if (text.isNotEmpty) shown[columnLetters(cell.column)] = text;
      }
      if (shown.isNotEmpty) found[rowNo] = shown;
      if (headerRow != null) continue;

      final matches = <SalesColumn, List<int>>{
        for (final c in SalesColumn.values) c: <int>[],
      };
      for (final cell in cells.values) {
        if (cell.type != XlsxCellType.text) continue;
        final key = buildStatusKey(cell.value);
        if (key.isEmpty) continue;
        for (final c in SalesColumn.values) {
          if (_profile.aliasKeys(c).contains(key)) matches[c]!.add(cell.column);
        }
      }
      final required = SalesColumn.values.where((c) => c.isRequired);
      final count = required.where((c) => matches[c]!.isNotEmpty).length;
      if (count == required.length) {
        headerRow = rowNo;
        headerMatches = matches;
      } else if (count > bestCount) {
        bestCount = count;
        bestRow = rowNo;
        bestMatches = matches;
      }
    }

    if (headerRow == null || headerMatches == null) {
      return _layout(
        LayoutProblem.requiredColumnsNotFound,
        sheet.name,
        sheetNames,
        found: found,
        missing: {
          for (final c in SalesColumn.values)
            if (c.isRequired && (bestRow == null || bestMatches![c]!.isEmpty))
              c,
        },
      );
    }
    final ambiguous = <SalesColumn, List<String>>{
      for (final MapEntry(:key, :value) in headerMatches.entries)
        if (value.length > 1) key: [for (final c in value) columnLetters(c)],
    };
    if (ambiguous.isNotEmpty) {
      return _layout(
        LayoutProblem.ambiguousColumn,
        sheet.name,
        sheetNames,
        found: found,
        ambiguous: ambiguous,
        headerRow: headerRow,
      );
    }
    final columns = <SalesColumn, int>{
      for (final MapEntry(:key, :value) in headerMatches.entries)
        if (value.isNotEmpty) key: value.single,
    };

    final lastRow = data.rows.isEmpty ? headerRow : data.rows.lastKey()!;
    if (lastRow - headerRow > _profile.maxDataRows) {
      return const SalesParseRefused(
        SalesSourceFailure(
          code: SalesSourceFailureCode.tooManyRows,
          detailCode: 'max_data_rows',
        ),
      );
    }

    final dates = ExcelDateParser(
      patterns: _profile.dateFormats,
      excelSerialDates: _profile.excelSerialDates,
      allowTimeOfDay: _profile.allowTimeOfDay,
      date1904: info.date1904,
    );
    final money = MoneyParser(_profile.moneyFormat);
    final totalLabels = {
      for (final l in _profile.totalRowLabels) buildStatusKey(l),
    };
    final rows = <RawSaleRow>[
      for (var r = headerRow + 1; r <= lastRow; r++)
        _row(
          sheet.name,
          r,
          data.rows[r] ?? const {},
          columns,
          dates,
          money,
          totalLabels,
        ),
    ];

    final flags = StructuralFlags(
      hiddenSheets: [
        for (final s in info.sheets)
          if (!s.visible) s.name,
      ],
      hiddenRows: data.hiddenRows.toList()..sort(),
      hiddenColumns: [
        for (final c in data.hiddenColumns.toList()..sort())
          if (c <= data.maxColumn) columnLetters(c),
      ],
      activeFilters: data.hasAutoFilter,
      mergedCellsInData: data.merges.any((m) => m.lastRow >= headerRow!),
      missingStatusColumn: !columns.containsKey(SalesColumn.status),
    );
    return SalesParsed(
      day: DayInput(
        selectedDate: _request.selectedDate,
        rows: rows,
        structuralFlags: flags,
        sourceSha256: _request.sha256,
      ),
      sheetName: sheet.name,
      headerRow: headerRow,
      columnLetters: {
        for (final MapEntry(:key, :value) in columns.entries)
          key: columnLetters(value),
      },
    );
  }

  SalesParseRefused _layout(
    LayoutProblem problem,
    String? sheetName,
    List<String> sheetNames, {
    Map<int, Map<String, String>> found = const {},
    Set<SalesColumn> missing = const {},
    Map<SalesColumn, List<String>> ambiguous = const {},
    int? headerRow,
  }) => SalesParseRefused(
    UnrecognizedLayoutFailure(
      problem: problem,
      sheetName: sheetName,
      sheetNames: List.unmodifiable(sheetNames),
      foundHeadersByRow: Map.unmodifiable(found),
      expectedColumns: _profile.columnAliases,
      missingColumns: Set.unmodifiable(missing),
      ambiguousColumns: Map.unmodifiable(ambiguous),
      headerRow: headerRow,
    ),
  );

  RawSaleRow _row(
    String sheet,
    int rowNo,
    Map<int, XlsxCell> cells,
    Map<SalesColumn, int> columns,
    ExcelDateParser dates,
    MoneyParser money,
    Set<String> totalLabels,
  ) {
    XlsxCell? at(SalesColumn c) {
      final col = columns[c];
      return col == null ? null : cells[col];
    }

    final mapped = <XlsxCell>[for (final c in SalesColumn.values) ?at(c)]
      ..sort((a, b) => a.column.compareTo(b.column));
    final location = CellLocation(sheet: sheet, row: rowNo);

    if (mapped.every(_isEmpty)) {
      return RawSaleRow(
        rowIndex: rowNo,
        location: location,
        kind: RowKind.blank,
      );
    }
    for (final cell in mapped) {
      if (cell.type == XlsxCellType.boolean ||
          cell.type == XlsxCellType.error) {
        return RawSaleRow(
          rowIndex: rowNo,
          location: CellLocation(
            sheet: sheet,
            row: rowNo,
            column: columnLetters(cell.column),
          ),
          kind: RowKind.invalidStructure,
        );
      }
    }

    final nameCell = at(SalesColumn.employeeName);
    final firstText = cells.values
        .where((c) => c.type == XlsxCellType.text && !_isEmpty(c))
        .firstOrNull;
    final isTotal = [nameCell, firstText].any(
      (c) =>
          c != null &&
          c.type == XlsxCellType.text &&
          _isTotalLabel(buildStatusKey(c.value), totalLabels),
    );

    // Date.
    LocalDate? date;
    String? rawDate;
    final dateCell = at(SalesColumn.date);
    if (dateCell != null && !_isEmpty(dateCell)) {
      switch (dateCell.type) {
        case XlsxCellType.text:
          rawDate = _clean(dateCell.value);
          date = dates.parseText(rawDate);
        case XlsxCellType.number:
          rawDate = dateCell.value;
          date = dates.parseSerial(dateCell.value);
        case XlsxCellType.uncachedFormula:
        case XlsxCellType.boolean:
        case XlsxCellType.error:
          break;
      }
    }

    // Amount.
    Money? amount;
    String? rawAmount;
    MoneyParseFailureCode? failure;
    final amountCell = at(SalesColumn.amount);
    if (amountCell?.type != XlsxCellType.uncachedFormula) {
      final MoneyParseResult parsed;
      if (amountCell == null || _isEmpty(amountCell)) {
        parsed = const MoneyParseFailure(MoneyParseFailureCode.emptyInput);
      } else if (amountCell.type == XlsxCellType.number) {
        parsed = _parseNumberText(money, amountCell.value);
      } else {
        // Text amounts follow the profile's number format exactly.
        parsed = money.parseText(_cap(amountCell.value));
      }
      switch (parsed) {
        case MoneyParseSuccess(:final value):
          amount = value;
        case MoneyParseFailure(:final code):
          failure = code;
          rawAmount = amountCell == null ? null : _cap(amountCell.value);
      }
    }

    return RawSaleRow(
      rowIndex: rowNo,
      location: location,
      kind: isTotal ? RowKind.totalOrSubtotal : RowKind.data,
      date: date,
      rawDateText: rawDate,
      employeeName: _textOf(nameCell),
      employeeExternalId: _textOf(at(SalesColumn.employeeId)),
      saleId: _textOf(at(SalesColumn.saleId)),
      status: _textOf(at(SalesColumn.status)),
      amount: amount,
      rawAmountText: rawAmount,
      parseFailureCode: failure,
      hasUncachedFormula: mapped.any(
        (c) => c.type == XlsxCellType.uncachedFormula,
      ),
    );
  }

  /// A total label, alone or followed by a non-letter (`Cəmi`, `Cəmi:`,
  /// `Cəmi məbləğ`), but not a longer word (`Totalyev`).
  static bool _isTotalLabel(String key, Set<String> labels) {
    for (final label in labels) {
      if (key == label) return true;
      if (key.startsWith(label) &&
          !_letterOrDigit.hasMatch(
            key.substring(label.length, label.length + 1),
          )) {
        return true;
      }
    }
    return false;
  }

  static MoneyParseResult _parseNumberText(MoneyParser money, String v) =>
      parseExcelNumberMoney(money, v);

  static bool _isEmpty(XlsxCell cell) =>
      cell.type == XlsxCellType.text && _clean(cell.value).isEmpty;

  static String? _textOf(XlsxCell? cell) {
    if (cell == null) return null;
    final String text;
    switch (cell.type) {
      case XlsxCellType.text:
        text = _clean(cell.value);
      case XlsxCellType.number:
        text = cell.value;
      case XlsxCellType.uncachedFormula:
      case XlsxCellType.boolean:
      case XlsxCellType.error:
        return null;
    }
    return text.isEmpty ? null : text;
  }

  static String _displayText(XlsxCell cell) {
    final text = switch (cell.type) {
      XlsxCellType.uncachedFormula => '',
      XlsxCellType.text => _clean(cell.value),
      _ => cell.value,
    };
    final runes = text.runes;
    return runes.length <= _maxHeaderRunes
        ? text
        : String.fromCharCodes(runes.take(_maxHeaderRunes));
  }

  /// Trim, NFC, strip control / zero-width characters, collapse whitespace
  /// (NBSP included), capped.
  static String _clean(String raw) => normalizeDisplayName(_cap(raw));

  static String _cap(String raw) {
    final runes = raw.runes;
    return runes.length <= _maxTextRunes
        ? raw
        : String.fromCharCodes(runes.take(_maxTextRunes));
  }
}

/// Numeric `<v>` text -> exact money via `MoneyParser.parseNumber`: whole
/// numbers as `int`; others through `double`, whose shortest decimal text
/// `parseNumber` re-parses and rejects past 2 decimals. No arithmetic.
MoneyParseResult parseExcelNumberMoney(MoneyParser money, String v) {
  if (RegExp(r'^-?\d{1,15}$').hasMatch(v)) {
    return money.parseNumber(int.parse(v));
  }
  final d = double.tryParse(v);
  if (d == null) {
    return const MoneyParseFailure(MoneyParseFailureCode.invalidCharacter);
  }
  return money.parseNumber(d);
}
