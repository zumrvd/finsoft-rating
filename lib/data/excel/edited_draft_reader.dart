import 'package:rating_core/rating_core.dart';

import 'excel_sales_source.dart' show parseExcelNumberMoney;
import 'xlsx_container_inspector.dart';
import 'xlsx_workbook_reader.dart';

/// What [readEditedAmounts] found: the amount of every ranked name in
/// minor units, or a refusal with a code and the cell it is about.
final class EditedAmounts {
  const EditedAmounts._(this.minorByName, this.code, this.cell);

  /// Every ranked name with its amount.
  const EditedAmounts.ok(Map<String, int> minorByName)
    : this._(minorByName, null, null);

  /// Refused: [code] says why, [cell] where (for example `D7`).
  const EditedAmounts.refused(String code, [String? cell])
    : this._(const {}, code, cell);

  /// Amount per name (empty when refused).
  final Map<String, int> minorByName;

  /// Why the file was refused, or `null`.
  final String? code;

  /// The cell the refusal is about, if any.
  final String? cell;
}

/// Reads the amounts back from a draft result file the user edited in
/// Excel (A-024), through the same safety checks as every import. Only the
/// ranking rows are read: rows [firstRow] to `firstRow + names.length - 1`
/// of [sheetName], name in column B and amount in column D. Rows may be in
/// any order, but each name in [names] must appear exactly once and every
/// amount must be a number, not negative, with at most 2 decimals. Rank,
/// count, the total row and the check sheet are ignored: the app computes
/// them again. Pure and sendable, so it can run in an isolate.
EditedAmounts readEditedAmounts(
  String path,
  String sheetName,
  int firstRow,
  List<String> names,
) {
  final read = readVerifiedXlsxParts(
    path,
    const ExcelGateConfig(),
    (name) => name.endsWith('.xml') || name.endsWith('.rels'),
  );
  final gate = read.code;
  if (gate != null) return EditedAmounts.refused('unreadable_${gate.name}');
  try {
    final parts = read.parts;
    final info = readWorkbookInfo(parts);
    final sheet = info.sheets.where((s) => s.name == sheetName).firstOrNull;
    if (sheet == null) return const EditedAmounts.refused('sheet_missing');
    final bytes = parts[sheet.partName];
    if (bytes == null) return const EditedAmounts.refused('sheet_missing');
    final shared = info.sharedStringsPart == null
        ? const <String>[]
        : readSharedStrings(
            parts[info.sharedStringsPart] ??
                (throw const XlsxReadError('missing_shared_strings')),
          );
    final data = readSheet(bytes, shared);
    final wanted = names.toSet();
    final money = MoneyParser(MoneyFormat.plain);
    final found = <String, int>{};
    for (var k = 0; k < names.length; k++) {
      final rowNo = firstRow + k;
      final row = data.rows[rowNo] ?? const <int, XlsxCell>{};
      final nameCell = row[2];
      final name = nameCell?.type == XlsxCellType.text
          ? nameCell!.value.trim()
          : null;
      if (name == null || !wanted.contains(name)) {
        return EditedAmounts.refused('name_changed', 'B$rowNo');
      }
      if (found.containsKey(name)) {
        return EditedAmounts.refused('name_repeated', 'B$rowNo');
      }
      final amount = row[4];
      if (amount == null || amount.type != XlsxCellType.number) {
        return EditedAmounts.refused('amount_not_number', 'D$rowNo');
      }
      switch (parseExcelNumberMoney(money, amount.value)) {
        case MoneyParseSuccess(:final value) when !value.isNegative:
          found[name] = value.minorUnits;
        case MoneyParseSuccess():
          return EditedAmounts.refused('amount_negative', 'D$rowNo');
        case MoneyParseFailure():
          return EditedAmounts.refused('amount_invalid', 'D$rowNo');
      }
    }
    return EditedAmounts.ok(found);
  } on XlsxReadError catch (e) {
    return EditedAmounts.refused('unreadable_${e.detail}');
  }
}
