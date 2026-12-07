import 'package:rating_core/rating_core.dart';

/// Canonical sheet name used by the mock blueprint dataset.
const String mockBlueprintSheetName = 'Satışlar';

/// Mock parser profile excluded statuses (A-007): the mock profile approves
/// `approved` and explicitly excludes `cancelled`.
const Set<String> mockBlueprintExcludedStatuses = <String>{'cancelled'};

/// Canonical run date (`2026-12-02`) from the blueprint mock fixture.
final LocalDate mockBlueprintRunDate = _parseDate('2026-12-02');

/// Secondary date (`2026-12-01`) present in row 9 of the mock fixture.
final LocalDate mockBlueprintExcludedDate = _parseDate('2026-12-01');

/// Employee ID of `Aysel Məmmədova` in [mockBlueprintEmployees].
const String mockAyselEmployeeId = 'emp-05';

/// Unresolved name appearing in row 8 of the mock fixture.
const String mockAyselShortName = 'Aysel M.';

/// Canonical roster name for `Aysel Məmmədova`.
const String mockAyselCanonicalName = 'Aysel Məmmədova';

/// Deterministic issue ID emitted for row 8 before `"Aysel M."` is resolved.
const String mockAyselUnresolvedIssueId = 'unresolvedEmployee:row:8';

/// Exact 12 fictional active employees from `documents/BLUEPRINT.md` Section 11.
final List<Employee> mockBlueprintEmployees =
    List<Employee>.unmodifiable(<Employee>[
      Employee(id: 'emp-01', fullName: 'Nigar Əliyeva', isActive: true),
      Employee(id: 'emp-02', fullName: 'Elçin Hüseynov', isActive: true),
      Employee(id: 'emp-03', fullName: 'Günel Qasımova', isActive: true),
      Employee(id: 'emp-04', fullName: 'İlkin Rzayev', isActive: true),
      Employee(id: 'emp-05', fullName: 'Aysel Məmmədova', isActive: true),
      Employee(id: 'emp-06', fullName: 'Tural Quliyev', isActive: true),
      Employee(id: 'emp-07', fullName: 'Çinarə Babayeva', isActive: true),
      Employee(id: 'emp-08', fullName: 'Ramin Əhmədov', isActive: true),
      Employee(id: 'emp-09', fullName: 'Şəfa Nəbiyeva', isActive: true),
      Employee(id: 'emp-10', fullName: 'Ülvi Cəfərov', isActive: true),
      Employee(id: 'emp-11', fullName: 'Leyla Isgəndərova', isActive: true),
      Employee(id: 'emp-12', fullName: 'Orxan Həsənli', isActive: true),
    ]);

/// Builds a [RosterSnapshot] with the 12 blueprint employees.
RosterSnapshot buildMockBlueprintRoster() =>
    RosterSnapshot(employees: mockBlueprintEmployees);

/// Builds the exact 9-row reference dataset from `documents/BLUEPRINT.md`
/// Section 11, optionally appending [extraRows] (e.g. a total row).
/// [row8Name] is the name written in row 8: the blueprint's short spelling
/// `Aysel M.` by default (unresolved, A-018), or the exact roster spelling.
List<RawSaleRow> buildMockBlueprintRows({
  List<RawSaleRow> extraRows = const <RawSaleRow>[],
  String row8Name = mockAyselShortName,
}) {
  RawSaleRow dataRow({
    required int rowIndex,
    required String rawDate,
    required String employeeName,
    required String status,
    required String rawAmount,
  }) => RawSaleRow(
    rowIndex: rowIndex,
    location: CellLocation(sheet: mockBlueprintSheetName, row: rowIndex),
    kind: RowKind.data,
    date: _parseDate(rawDate),
    rawDateText: rawDate,
    employeeName: employeeName,
    status: status,
    amount: _parseAmount(rawAmount),
    rawAmountText: rawAmount,
  );

  return <RawSaleRow>[
    dataRow(
      rowIndex: 1,
      rawDate: '2026-12-02',
      employeeName: 'Nigar Əliyeva',
      status: 'Approved',
      rawAmount: '1520.50',
    ),
    dataRow(
      rowIndex: 2,
      rawDate: '2026-12-02',
      employeeName: 'Nigar Əliyeva',
      status: 'Approved',
      rawAmount: '1900.00',
    ),
    dataRow(
      rowIndex: 3,
      rawDate: '2026-12-02',
      employeeName: 'Elçin Hüseynov',
      status: 'Approved',
      rawAmount: '1200.00',
    ),
    dataRow(
      rowIndex: 4,
      rawDate: '2026-12-02',
      employeeName: 'Elçin Hüseynov',
      status: 'Approved',
      rawAmount: '900.00',
    ),
    dataRow(
      rowIndex: 5,
      rawDate: '2026-12-02',
      employeeName: 'GÜNEL QASIMOVA',
      status: 'Approved',
      rawAmount: '2100.00',
    ),
    dataRow(
      rowIndex: 6,
      rawDate: '2026-12-02',
      employeeName: 'İlkin Rzayev',
      status: 'Approved',
      rawAmount: '950.00',
    ),
    dataRow(
      rowIndex: 7,
      rawDate: '2026-12-02',
      employeeName: 'Ramin Əhmədov',
      status: 'Cancelled',
      rawAmount: '400.00',
    ),
    dataRow(
      rowIndex: 8,
      rawDate: '2026-12-02',
      employeeName: row8Name,
      status: 'Approved',
      rawAmount: '300.00',
    ),
    dataRow(
      rowIndex: 9,
      rawDate: '2026-12-01',
      employeeName: 'Tural Quliyev',
      status: 'Approved',
      rawAmount: '500.00',
    ),
    ...extraRows,
  ];
}

/// Builds a [DayInput] for the mock blueprint dataset.
DayInput buildMockBlueprintDay({
  LocalDate? selectedDate,
  List<RawSaleRow> extraRows = const <RawSaleRow>[],
  String row8Name = mockAyselShortName,
}) => DayInput(
  selectedDate: selectedDate,
  rows: buildMockBlueprintRows(extraRows: extraRows, row8Name: row8Name),
);

/// Builds a [RowKind.totalOrSubtotal] row at [rowIndex] (default `10`) by
/// parsing [rawAmount] via `MoneyParser(MoneyFormat.plain)`.
RawSaleRow buildMockBlueprintTotalRow(String rawAmount, {int rowIndex = 10}) =>
    RawSaleRow(
      rowIndex: rowIndex,
      location: CellLocation(sheet: mockBlueprintSheetName, row: rowIndex),
      kind: RowKind.totalOrSubtotal,
      amount: _parseAmount(rawAmount),
      rawAmountText: rawAmount,
    );

Money _parseAmount(String raw) {
  final parser = MoneyParser(MoneyFormat.plain);
  final result = parser.parseText(raw);
  return switch (result) {
    MoneyParseSuccess(:final value) => value,
    MoneyParseFailure(:final code) => throw StateError(
      'Failed to parse mock blueprint amount "$raw": $code',
    ),
  };
}

LocalDate _parseDate(String raw) {
  final parsed = LocalDate.tryParse(raw);
  if (parsed == null) {
    throw StateError('Failed to parse mock blueprint date "$raw".');
  }
  return parsed;
}
