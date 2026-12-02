import '../money/money.dart';
import '../money/money_parse_result.dart';
import 'local_date.dart';

/// Structural classification of a worksheet row parsed from an import file.
enum RowKind {
  /// Regular sales row.
  data,

  /// Completely blank row.
  blank,

  /// Total or subtotal summary row detected in the sheet.
  totalOrSubtotal,

  /// Row whose layout or cell types violate expected structure.
  invalidStructure,
}

/// 1-based coordinate identifying a spreadsheet sheet, row, and optional column.
final class CellLocation {
  /// Creates a [CellLocation] with a 1-based [row] (`>= 1`).
  ///
  /// Throws [ArgumentError] if [row] is less than `1`.
  CellLocation({required this.sheet, required this.row, this.column}) {
    if (row < 1) {
      throw ArgumentError.value(row, 'row', 'Row must be >= 1.');
    }
  }

  /// Worksheet name.
  final String sheet;

  /// 1-based row number.
  final int row;

  /// Optional column identifier (letter or header key).
  final String? column;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CellLocation &&
          sheet == other.sheet &&
          row == other.row &&
          column == other.column);

  @override
  int get hashCode => Object.hash(sheet, row, column);

  @override
  String toString() => column == null
      ? 'CellLocation(sheet: $sheet, row: $row)'
      : 'CellLocation(sheet: $sheet, row: $row, column: $column)';
}

/// Raw parsed representation of a single row from a sales export file.
final class RawSaleRow {
  /// Creates a [RawSaleRow] with a 1-based [rowIndex] (`>= 1`).
  ///
  /// Throws [ArgumentError] if [rowIndex] is less than `1`.
  RawSaleRow({
    required this.rowIndex,
    required this.location,
    required this.kind,
    this.date,
    this.rawDateText,
    this.employeeName,
    this.employeeExternalId,
    this.saleId,
    this.status,
    this.amount,
    this.rawAmountText,
    this.parseFailureCode,
    this.hasUncachedFormula = false,
  }) {
    if (rowIndex < 1) {
      throw ArgumentError.value(rowIndex, 'rowIndex', 'rowIndex must be >= 1.');
    }
  }

  /// 1-based source row index.
  final int rowIndex;

  /// Source cell coordinate for diagnostics and audit references.
  final CellLocation location;

  /// Structural kind of this row.
  final RowKind kind;

  /// Parsed calendar date, if valid.
  final LocalDate? date;

  /// Original date cell text when date parsing failed or needs reporting.
  final String? rawDateText;

  /// Raw employee name cell text.
  final String? employeeName;

  /// Optional employee external identifier from the file.
  final String? employeeExternalId;

  /// Optional unique sale identifier from the file.
  final String? saleId;

  /// Raw sale status text, if a status column is present.
  final String? status;

  /// Parsed exact monetary amount, if valid.
  final Money? amount;

  /// Original amount cell text when amount parsing failed.
  final String? rawAmountText;

  /// Machine-readable reason why amount parsing failed, if applicable.
  final MoneyParseFailureCode? parseFailureCode;

  /// Whether any required cell in this row had a formula without a cached
  /// value.
  final bool hasUncachedFormula;
}

/// Workbook structural anomalies detected while reading a sales export.
final class StructuralFlags {
  /// Creates an immutable [StructuralFlags] snapshot.
  StructuralFlags({
    List<String> hiddenSheets = const <String>[],
    List<int> hiddenRows = const <int>[],
    List<String> hiddenColumns = const <String>[],
    this.activeFilters = false,
    this.mergedCellsInData = false,
    this.missingStatusColumn = false,
  }) : hiddenSheets = List<String>.unmodifiable(hiddenSheets),
       hiddenRows = List<int>.unmodifiable(hiddenRows),
       hiddenColumns = List<String>.unmodifiable(hiddenColumns);

  /// Names of hidden worksheets present in the workbook.
  final List<String> hiddenSheets;

  /// 1-based indices of hidden rows inside the data sheet.
  final List<int> hiddenRows;

  /// Column identifiers of hidden columns inside the data sheet.
  final List<String> hiddenColumns;

  /// Whether auto-filters are active on the data sheet.
  final bool activeFilters;

  /// Whether merged cells intersect the data region.
  final bool mergedCellsInData;

  /// Whether the configured status column was absent from the header.
  final bool missingStatusColumn;
}

/// Immutable input bundle representing a parsed sales file for a single run.
final class DayInput {
  /// Creates an immutable [DayInput].
  DayInput({
    this.selectedDate,
    List<RawSaleRow> rows = const <RawSaleRow>[],
    StructuralFlags? structuralFlags,
    this.sourceSha256,
  }) : rows = List<RawSaleRow>.unmodifiable(rows),
       structuralFlags = structuralFlags ?? StructuralFlags();

  /// User-selected calendar date to evaluate, if already chosen.
  final LocalDate? selectedDate;

  /// Unmodifiable list of parsed worksheet rows.
  final List<RawSaleRow> rows;

  /// Structural flags observed while reading the workbook.
  final StructuralFlags structuralFlags;

  /// Optional lowercase hex SHA-256 digest of the copied source workbook.
  final String? sourceSha256;
}
