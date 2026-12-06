/// Cell styles of exported workbooks (indexes into `cellXfs`).
abstract final class ExportStyle {
  /// Plain text.
  static const int text = 0;

  /// Bold text (title, headers, total label).
  static const int boldText = 1;

  /// Count, number format `0`.
  static const int count = 2;

  /// Money, number format `#,##0.00`.
  static const int money = 3;

  /// Bold count (total row).
  static const int boldCount = 4;

  /// Bold money (total row).
  static const int boldMoney = 5;
}

/// One cell of an exported sheet.
sealed class ExportCell {
  const ExportCell(this.style);

  /// Index into [ExportStyle].
  final int style;
}

/// A text cell (always inert text, never a formula).
final class ExportText extends ExportCell {
  /// Creates an [ExportText].
  const ExportText(this.text, [super.style = ExportStyle.text]);

  /// Exact text.
  final String text;

  @override
  bool operator ==(Object other) =>
      other is ExportText && other.text == text && other.style == style;

  @override
  int get hashCode => Object.hash(text, style);

  @override
  String toString() => 'ExportText(len ${text.length}, style $style)';
}

/// A numeric cell; [value] is exact decimal text (`Money.toCanonicalString`
/// or an integer), never produced by `double` arithmetic.
final class ExportNumber extends ExportCell {
  /// Creates an [ExportNumber].
  const ExportNumber(this.value, super.style);

  /// Decimal text written as `<v>`.
  final String value;

  @override
  bool operator ==(Object other) =>
      other is ExportNumber && other.value == value && other.style == style;

  @override
  int get hashCode => Object.hash(value, style);

  @override
  String toString() => 'ExportNumber($value, style $style)';
}

/// One sheet: rows of cells (`null` = empty), column widths, frozen rows.
final class ExportSheet {
  /// Creates an [ExportSheet].
  const ExportSheet({
    required this.name,
    required this.rows,
    required this.columnWidths,
    required this.frozenRows,
  });

  /// Sheet name.
  final String name;

  /// Row `i` is spreadsheet row `i + 1`.
  final List<List<ExportCell?>> rows;

  /// Width of each column in characters.
  final List<int> columnWidths;

  /// Rows frozen at the top (0 = none).
  final int frozenRows;
}

/// One ranked row as the verifier expects to read it back.
final class ExportRankRow {
  /// Creates an [ExportRankRow].
  const ExportRankRow(this.rank, this.name, this.totalMinor, this.count);

  /// Competition rank.
  final int rank;

  /// Roster display name.
  final String name;

  /// Total in minor units.
  final int totalMinor;

  /// Approved row count.
  final int count;
}

/// The full logical workbook plus the ranking facts it must contain.
final class ExportWorkbook {
  /// Creates an [ExportWorkbook].
  const ExportWorkbook({
    required this.sheets,
    required this.rankRows,
    required this.grandTotalMinor,
    required this.firstRankRow,
  });

  /// Sheets in order (ranking sheet first).
  final List<ExportSheet> sheets;

  /// Ranked rows in ranking order.
  final List<ExportRankRow> rankRows;

  /// Grand total in minor units.
  final int grandTotalMinor;

  /// 1-based sheet row of the first ranked row on the ranking sheet.
  final int firstRankRow;
}
