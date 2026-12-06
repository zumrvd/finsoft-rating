import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:finsoft_rating/application/ports/app_failure.dart';
import 'package:finsoft_rating/application/ports/clock.dart';
import 'package:finsoft_rating/application/ports/parser_profile.dart';
import 'package:finsoft_rating/application/ports/sales_source.dart';
import 'package:finsoft_rating/data/excel/excel_gate_failure.dart';
import 'package:finsoft_rating/data/excel/excel_sales_source.dart';
import 'package:finsoft_rating/data/files/local_file_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rating_core/rating_core.dart';

import 'xlsx_test_builder.dart';

final class _FixedClock implements Clock {
  @override
  DateTime nowUtc() => DateTime.utc(2026, 12, 2, 9);
}

Directory _tempDir() {
  final dir = Directory.systemTemp.createTempSync('finsoft_s19_');
  addTearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });
  return dir;
}

String _fixture(String name) => p.join('test', 'fixtures', name);

final LocalDate _runDate = LocalDate(2026, 12, 2);

const List<(String, String)> _roster = [
  ('emp-01', 'Nigar Əliyeva'),
  ('emp-02', 'Elçin Hüseynov'),
  ('emp-03', 'Günel Qasımova'),
  ('emp-04', 'İlkin Rzayev'),
  ('emp-05', 'Aysel Məmmədova'),
  ('emp-06', 'Tural Quliyev'),
  ('emp-07', 'Çinarə Babayeva'),
  ('emp-08', 'Ramin Əhmədov'),
  ('emp-09', 'Şəfa Nəbiyeva'),
  ('emp-10', 'Ülvi Cəfərov'),
  ('emp-11', 'Leyla Isgəndərova'),
  ('emp-12', 'Orxan Həsənli'),
];

RosterSnapshot _mockRoster({bool ayselAlias = false}) => RosterSnapshot(
  employees: [
    for (final (id, name) in _roster)
      Employee(id: id, fullName: name, isActive: true),
  ],
  aliases: [
    if (ayselAlias)
      EmployeeAlias(id: 'al-1', employeeId: 'emp-05', aliasName: 'Aysel M.'),
  ],
);

RatingSettings _settings(ParserProfile profile) => RatingSettings(
  approvedStatuses: profile.approvedStatuses,
  excludedStatuses: profile.excludedStatuses,
);

ExcelSalesSource _source({
  SalesWorkbookParser parser = parseSalesWorkbook,
  Duration? parseTimeout,
}) => ExcelSalesSource(
  LocalFileStore(_FixedClock()),
  parser: parser,
  parseTimeout: parseTimeout,
);

Future<Result<SalesReading, AppFailure>> _read(
  String path,
  Directory temp, {
  ParserProfile? profile,
  LocalDate? selectedDate,
  ExcelSalesSource? source,
}) => (source ?? _source()).readDay(
  sourcePath: path,
  profile: profile ?? ParserProfile.defaultMockProfile(),
  selectedDate: selectedDate,
  tempRootDir: temp.path,
);

SalesReading _ok(Result<SalesReading, AppFailure> r) => switch (r) {
  Ok(:final value) => value,
  Err(:final error) => fail('expected Ok, got $error'),
};

AppFailure _err(Result<SalesReading, AppFailure> r) => switch (r) {
  Ok() => fail('expected Err'),
  Err(:final error) => error,
};

RawSaleRow _row(DayInput day, int rowIndex) =>
    day.rows.singleWhere((r) => r.rowIndex == rowIndex);

void _expectNoStagedFile(Directory temp) =>
    expect(temp.listSync(recursive: true), isEmpty);

ParserProfile _profileWith({
  List<DatePattern>? dateFormats,
  bool? allowTimeOfDay,
  int? maxDataRows,
  int? headerSearchMaxRows,
  String? sheetName,
}) {
  final d = ParserProfile.defaultMockProfile();
  return ParserProfile(
    sheetName: sheetName ?? d.sheetName,
    headerSearchMaxRows: headerSearchMaxRows ?? d.headerSearchMaxRows,
    maxDataRows: maxDataRows ?? d.maxDataRows,
    columnAliases: d.columnAliases,
    approvedStatuses: d.approvedStatuses,
    excludedStatuses: d.excludedStatuses,
    decimalSeparator: d.decimalSeparator,
    thousandsSeparators: d.thousandsSeparators,
    currencySymbols: d.currencySymbols,
    dateFormats: dateFormats ?? d.dateFormats,
    excelSerialDates: d.excelSerialDates,
    allowTimeOfDay: allowTimeOfDay ?? d.allowTimeOfDay,
    totalRowLabels: d.totalRowLabels,
  );
}

SalesParseOutcome _spinForever(SalesParseRequest request) {
  while (true) {}
}

SalesParseOutcome _throwing(SalesParseRequest request) =>
    throw StateError('parser bug');

void main() {
  group('ExcelSalesSource on the S17 fixtures', () {
    test(
      'finsoft_mock_basic.xlsx feeds buildRanking: 8,870.50 and 12 rows',
      () async {
        final temp = _tempDir();
        final path = _fixture('finsoft_mock_basic.xlsx');
        final reading = _ok(await _read(path, temp, selectedDate: _runDate));
        final day = reading.day;

        final sha = sha256.convert(File(path).readAsBytesSync()).toString();
        expect(reading.sha256, sha);
        expect(day.sourceSha256, sha);
        expect(File(reading.stagedPath).existsSync(), isTrue);
        expect(p.isWithin(temp.path, reading.stagedPath), isTrue);
        expect(reading.sheetName, 'Sheet1');
        expect(reading.headerRow, 1);
        expect(reading.columnLetters, {
          SalesColumn.date: 'A',
          SalesColumn.employeeName: 'B',
          SalesColumn.status: 'C',
          SalesColumn.amount: 'D',
        });
        expect(day.selectedDate, _runDate);
        expect(day.rows.map((r) => r.rowIndex), [2, 3, 4, 5, 6, 7, 8, 9, 10]);
        expect(day.rows.every((r) => r.kind == RowKind.data), isTrue);
        expect(_row(day, 2).location, CellLocation(sheet: 'Sheet1', row: 2));
        expect(_row(day, 2).amount, Money.fromMinorUnits(152050));
        expect(_row(day, 2).date, _runDate);
        expect(_row(day, 2).status, 'Approved');
        expect(_row(day, 6).employeeName, 'GÜNEL QASIMOVA');
        expect(_row(day, 10).date, LocalDate(2026, 12, 1));
        final flags = day.structuralFlags;
        expect(flags.hiddenSheets, isEmpty);
        expect(flags.hiddenRows, isEmpty);
        expect(flags.hiddenColumns, isEmpty);
        expect(flags.activeFilters, isFalse);
        expect(flags.mergedCellsInData, isFalse);
        expect(flags.missingStatusColumn, isFalse);

        final profile = ParserProfile.defaultMockProfile();
        final result = buildRanking(
          day,
          _mockRoster(ayselAlias: true),
          _settings(profile),
        );
        expect(result.canExport, isTrue);
        expect(result.reconciliation!.allPassed, isTrue);
        final rows = result.reconciliation!.rowAccounting;
        expect(rows.rowsRead, 9);
        expect(rows.approvedCount, 7);
        expect(rows.excludedStatusCount, 1);
        expect(rows.excludedDateCount, 1);
        final money = result.reconciliation!.moneyAccounting;
        expect(money.approvedInputSum, Money.fromMinorUnits(887050));
        expect(money.rankingTotalSum, Money.fromMinorUnits(887050));
        expect(result.rankedRows, hasLength(12));
        expect(result.rankedRows.first.employeeId, 'emp-01');
        expect(result.rankedRows.first.total, Money.fromMinorUnits(342050));
      },
    );

    test('finsoft_mock_edge_cases.xlsx: header row 3, blanks, total row, '
        'multiple dates, negative / over-ceiling / duplicate rows', () async {
      final temp = _tempDir();
      final reading = _ok(
        await _read(_fixture('finsoft_mock_edge_cases.xlsx'), temp),
      );
      final day = reading.day;
      expect(reading.headerRow, 3);
      expect(day.rows.first.rowIndex, 4);
      expect(day.rows.last.rowIndex, 19);
      expect(
        [
          for (final r in day.rows)
            if (r.kind == RowKind.blank) r.rowIndex,
        ],
        [6, 13, 18],
      );
      final total = _row(day, 19);
      expect(total.kind, RowKind.totalOrSubtotal);
      expect(total.amount, Money.fromMinorUnits(15795150));
      expect(_row(day, 5).amount, Money.fromMinorUnits(-15000));
      expect(_row(day, 7).amount, Money.fromMinorUnits(15000000));
      expect(_row(day, 14).amount, Money.fromMinorUnits(125050));
      expect(_row(day, 15).amount, Money.fromMinorUnits(95000));
      expect(_row(day, 16).amount, Money.fromMinorUnits(70000));
      final comma = _row(day, 17);
      expect(comma.amount, isNull);
      expect(comma.rawAmountText, '1 250,50');
      expect(comma.parseFailureCode, isNotNull);

      final profile = ParserProfile.defaultMockProfile();
      final codes = buildRanking(
        day,
        _mockRoster(),
        _settings(profile),
      ).issues.map((i) => i.code).toSet();
      expect(codes, contains(ValidationIssueCode.multipleDatesPresent));
      expect(codes, contains(ValidationIssueCode.blankRowsIgnored));
      expect(codes, contains(ValidationIssueCode.totalRowsExcluded));

      final onDate = buildRanking(
        DayInput(
          selectedDate: _runDate,
          rows: day.rows,
          structuralFlags: day.structuralFlags,
          sourceSha256: day.sourceSha256,
        ),
        _mockRoster(),
        _settings(profile),
      );
      final dated = onDate.issues.map((i) => i.code).toSet();
      expect(dated, contains(ValidationIssueCode.negativeAmount));
      expect(dated, contains(ValidationIssueCode.overRowCeiling));
      expect(dated, contains(ValidationIssueCode.possibleDuplicateRow));
      expect(dated, contains(ValidationIssueCode.zeroAmount));
      expect(dated, contains(ValidationIssueCode.unparseableAmount));
      expect(onDate.canExport, isFalse);
      final totals = onDate.issues.singleWhere(
        (i) => i.code == ValidationIssueCode.totalRowsExcluded,
      );
      expect(totals.params['fileReportedTotal'], '157951.50');
    });

    test(
      'finsoft_mock_hidden_and_filter.xlsx fills every structural flag',
      () async {
        final temp = _tempDir();
        final day = _ok(
          await _read(_fixture('finsoft_mock_hidden_and_filter.xlsx'), temp),
        ).day;
        final flags = day.structuralFlags;
        expect(flags.hiddenSheets, ['Arxiv', 'Sistem']);
        expect(flags.hiddenRows, [5]);
        expect(flags.hiddenColumns, ['E']);
        expect(flags.activeFilters, isTrue);
        expect(flags.mergedCellsInData, isTrue);
        expect(flags.missingStatusColumn, isFalse);
        // The hidden row is still read: hiding never drops data silently.
        expect(_row(day, 5).employeeName, 'İlkin Rzayev');
        expect(_row(day, 8).employeeName, isNull);
      },
    );

    test('finsoft_mock_uncached_formula.xlsx sets hasUncachedFormula and '
        'buildRanking blocks', () async {
      final temp = _tempDir();
      final day = _ok(
        await _read(
          _fixture('finsoft_mock_uncached_formula.xlsx'),
          temp,
          selectedDate: _runDate,
        ),
      ).day;
      final formulaRow = _row(day, 4);
      expect(formulaRow.hasUncachedFormula, isTrue);
      expect(formulaRow.amount, isNull);
      expect(formulaRow.rawAmountText, isNull);
      expect(_row(day, 2).hasUncachedFormula, isFalse);
      final result = buildRanking(
        day,
        _mockRoster(),
        _settings(ParserProfile.defaultMockProfile()),
      );
      expect(result.canExport, isFalse);
      final issue = result.issues.singleWhere(
        (i) => i.code == ValidationIssueCode.uncachedFormula,
      );
      expect(issue.severity, IssueSeverity.blocking);
      expect(issue.rowIndex, 4);
    });

    test('finsoft_mock_unrecognized_headers.xlsx fails with found vs '
        'expected headers and leaves no staged file', () async {
      final temp = _tempDir();
      final error = _err(
        await _read(_fixture('finsoft_mock_unrecognized_headers.xlsx'), temp),
      );
      expect(error, isA<UnrecognizedLayoutFailure>());
      final layout = error as UnrecognizedLayoutFailure;
      expect(layout.problem, LayoutProblem.requiredColumnsNotFound);
      expect(layout.sheetName, 'Sheet1');
      expect(layout.foundHeadersByRow[1], {
        'A': 'Sənəd №',
        'B': 'Filial',
        'C': 'Kateqoriya',
        'D': 'Say',
      });
      expect(layout.foundHeadersByRow[2], {
        'A': 'S-0001',
        'B': 'Mərkəz',
        'C': 'A',
        'D': '3',
      });
      expect(layout.foundHeadersByRow.keys, [1, 2, 3]);
      expect(layout.missingColumns, {
        SalesColumn.employeeName,
        SalesColumn.amount,
        SalesColumn.date,
      });
      expect(layout.expectedColumns[SalesColumn.amount], ['Amount']);
      expect(layout.expectedColumns[SalesColumn.employeeName], ['Employee']);
      expect(layout.expectedColumns[SalesColumn.date], ['Date']);
      expect(layout.toString(), isNot(contains('Filial')));
      _expectNoStagedFile(temp);
    });

    test('finsoft_mock_no_status_col.xlsx sets missingStatusColumn', () async {
      final temp = _tempDir();
      final reading = _ok(
        await _read(
          _fixture('finsoft_mock_no_status_col.xlsx'),
          temp,
          selectedDate: _runDate,
        ),
      );
      expect(reading.day.structuralFlags.missingStatusColumn, isTrue);
      expect(reading.columnLetters.containsKey(SalesColumn.status), isFalse);
      expect(reading.day.rows.every((r) => r.status == null), isTrue);
      final issue =
          buildRanking(
            reading.day,
            _mockRoster(),
            _settings(ParserProfile.defaultMockProfile()),
          ).issues.singleWhere(
            (i) => i.code == ValidationIssueCode.missingStatusColumn,
          );
      expect(issue.severity, IssueSeverity.needsConfirmation);
    });

    test('finsoft_mock_status_variants.xlsx: case/padding variants approve; '
        'blank and pending block as unknownStatus', () async {
      final temp = _tempDir();
      final day = _ok(
        await _read(
          _fixture('finsoft_mock_status_variants.xlsx'),
          temp,
          selectedDate: _runDate,
        ),
      ).day;
      expect(day.rows.map((r) => r.status), [
        'APPROVED',
        'Approved',
        null,
        'pending',
        'Cancelled',
        'approved',
      ]);
      final result = buildRanking(
        day,
        _mockRoster(),
        _settings(ParserProfile.defaultMockProfile()),
      );
      final unknown = result.issues
          .where((i) => i.code == ValidationIssueCode.unknownStatus)
          .toList();
      expect(unknown.map((i) => i.rowIndex).toSet(), {4, 5});
      expect(
        unknown.every((i) => i.severity == IssueSeverity.blocking),
        isTrue,
      );
      expect(result.canExport, isFalse);
      expect(result.statusExclusionCounts, {'cancelled': 1});
    });

    test('finsoft_mock_datetime_and_serial.xlsx: serials exact, time cell '
        'is unparseable by default, dd.MM.yyyy only when configured', () async {
      final temp = _tempDir();
      final path = _fixture('finsoft_mock_datetime_and_serial.xlsx');
      final day = _ok(await _read(path, temp, selectedDate: _runDate)).day;
      expect(_row(day, 2).date, _runDate);
      expect(_row(day, 3).date, isNull);
      expect(_row(day, 3).rawDateText, '46358.75');
      expect(_row(day, 4).date, isNull);
      expect(_row(day, 4).rawDateText, '02.12.2026');
      expect(_row(day, 5).date, LocalDate(2026, 12, 1));
      final issues = buildRanking(
        day,
        _mockRoster(),
        _settings(ParserProfile.defaultMockProfile()),
      ).issues.where((i) => i.code == ValidationIssueCode.unparseableDate);
      expect(issues.map((i) => i.rowIndex).toSet(), {3, 4});

      final dotted = _ok(
        await _read(
          path,
          temp,
          profile: _profileWith(
            dateFormats: const [
              DatePattern.isoYearMonthDay,
              DatePattern.dayMonthYearDot,
            ],
          ),
        ),
      ).day;
      expect(_row(dotted, 4).date, _runDate);
      expect(_row(dotted, 3).date, isNull);

      final timed = _ok(
        await _read(path, temp, profile: _profileWith(allowTimeOfDay: true)),
      ).day;
      expect(_row(timed, 3).date, _runDate);
    });

    test('finsoft_mock_duplicate_headers.xlsx is refused as ambiguous, '
        'never guessed', () async {
      final temp = _tempDir();
      final error = _err(
        await _read(_fixture('finsoft_mock_duplicate_headers.xlsx'), temp),
      );
      final layout = error as UnrecognizedLayoutFailure;
      expect(layout.problem, LayoutProblem.ambiguousColumn);
      expect(layout.ambiguousColumns, {
        SalesColumn.amount: ['D', 'E'],
      });
      expect(layout.headerRow, 1);
      _expectNoStagedFile(temp);
    });

    test('finsoft_mock_formula_injection.xlsx reads payloads as inert text '
        'that stays unresolved', () async {
      final temp = _tempDir();
      final day = _ok(
        await _read(
          _fixture('finsoft_mock_formula_injection.xlsx'),
          temp,
          selectedDate: _runDate,
        ),
      ).day;
      expect(day.rows.map((r) => r.employeeName), [
        'Nigar Əliyeva',
        "=CMD|' /C calc'!A0",
        '+1+1',
        '-2+3',
        '@SUM(1+1)',
      ]);
      expect(day.rows.every((r) => !r.hasUncachedFormula), isTrue);
      expect(day.rows.every((r) => r.kind == RowKind.data), isTrue);
      final result = buildRanking(
        day,
        _mockRoster(),
        _settings(ParserProfile.defaultMockProfile()),
      );
      final unresolved = result.issues
          .where((i) => i.code == ValidationIssueCode.unresolvedEmployee)
          .map((i) => i.rowIndex)
          .toSet();
      expect(unresolved, {3, 4, 5, 6});
      expect(result.canExport, isFalse);
    });
  });

  group('ExcelSalesSource refusals and limits', () {
    test('a gate refusal is returned as is and nothing stays staged', () async {
      final temp = _tempDir();
      final error = _err(
        await _read(_fixture('hostile_macro_as_xlsx.xlsx'), temp),
      );
      expect(error, isA<ExcelGateFailure>());
      expect(
        (error as ExcelGateFailure).code,
        ExcelGateFailureCode.macroNotAllowed,
      );
      _expectNoStagedFile(temp);
    });

    test('more rows than maxDataRows is refused and cleaned up', () async {
      final temp = _tempDir();
      final path = _fixture('finsoft_mock_basic.xlsx');
      final error = _err(
        await _read(path, temp, profile: _profileWith(maxDataRows: 8)),
      );
      expect(
        (error as SalesSourceFailure).code,
        SalesSourceFailureCode.tooManyRows,
      );
      _expectNoStagedFile(temp);
      final ok = _ok(
        await _read(path, temp, profile: _profileWith(maxDataRows: 9)),
      );
      expect(ok.day.rows, hasLength(9));
    });

    test('a named sheet is read even when hidden; a missing one lists the '
        'sheets', () async {
      final temp = _tempDir();
      final path = _fixture('finsoft_mock_hidden_and_filter.xlsx');
      final archive = _ok(
        await _read(path, temp, profile: _profileWith(sheetName: 'Arxiv')),
      );
      expect(archive.sheetName, 'Arxiv');
      expect(archive.day.rows.single.employeeName, 'Ramin Əhmədov');
      expect(archive.day.structuralFlags.hiddenSheets, ['Arxiv', 'Sistem']);
      expect(archive.day.rows.single.location.sheet, 'Arxiv');

      final error = _err(
        await _read(path, temp, profile: _profileWith(sheetName: 'Yox')),
      );
      final layout = error as UnrecognizedLayoutFailure;
      expect(layout.problem, LayoutProblem.sheetNotFound);
      expect(layout.sheetNames, ['Sheet1', 'Arxiv', 'Sistem']);
    });

    test('a header below headerSearchMaxRows is not found', () async {
      final temp = _tempDir();
      final error = _err(
        await _read(
          _fixture('finsoft_mock_edge_cases.xlsx'),
          temp,
          profile: _profileWith(headerSearchMaxRows: 2),
        ),
      );
      final layout = error as UnrecognizedLayoutFailure;
      expect(layout.problem, LayoutProblem.requiredColumnsNotFound);
      expect(layout.foundHeadersByRow.keys, [1]);
    });

    test(
      'a parse that runs too long is killed, refused and cleaned up',
      () async {
        final temp = _tempDir();
        final error = _err(
          await _read(
            _fixture('finsoft_mock_basic.xlsx'),
            temp,
            source: _source(
              parser: _spinForever,
              parseTimeout: const Duration(milliseconds: 300),
            ),
          ),
        );
        expect(
          (error as SalesSourceFailure).code,
          SalesSourceFailureCode.readTimeout,
        );
        _expectNoStagedFile(temp);
      },
    );

    test('a parser crash fails closed and is cleaned up', () async {
      final temp = _tempDir();
      final error = _err(
        await _read(
          _fixture('finsoft_mock_basic.xlsx'),
          temp,
          source: _source(parser: _throwing),
        ),
      );
      expect(
        (error as SalesSourceFailure).code,
        SalesSourceFailureCode.readFailed,
      );
      _expectNoStagedFile(temp);
    });
  });

  group('ExcelSalesSource on synthetic workbooks', () {
    Future<Result<SalesReading, AppFailure>> readSynthetic(
      Directory temp,
      List<TestSheet> sheets, {
      String? sharedStringsXml,
      String workbookPr = '',
      ParserProfile? profile,
    }) {
      final src = p.join(temp.path, 'src', 'book.xlsx');
      Directory(p.dirname(src)).createSync(recursive: true);
      writeTestXlsx(
        src,
        sheets,
        sharedStringsXml: sharedStringsXml,
        workbookPr: workbookPr,
      );
      final staging = Directory(p.join(temp.path, 'staging'));
      return _read(src, staging, profile: profile);
    }

    test('a DOCTYPE in a part is refused as a corrupt workbook', () async {
      final temp = _tempDir();
      final xml =
          '<?xml version="1.0"?><!DOCTYPE x [<!ENTITY a "aaaa">]>'
          '<worksheet xmlns="$nsMain"><sheetData>${header()}'
          '</sheetData></worksheet>';
      final error = _err(
        await readSynthetic(temp, [(name: 'S', state: null, xml: xml)]),
      );
      expect(
        (error as SalesSourceFailure).code,
        SalesSourceFailureCode.corruptWorkbook,
      );
      expect(error.detailCode, 'doctype');
      _expectNoStagedFile(Directory(p.join(temp.path, 'staging')));
    });

    test('malformed XML is refused as a corrupt workbook', () async {
      final temp = _tempDir();
      final error = _err(
        await readSynthetic(temp, [
          (
            name: 'S',
            state: null,
            xml: worksheet('<sheetData>${header()}<row r="2"><c r="A2">'),
          ),
        ]),
      );
      expect(
        (error as SalesSourceFailure).code,
        SalesSourceFailureCode.corruptWorkbook,
      );
    });

    test('prefixed namespaces, missing r attributes, rich shared strings, '
        'cached formula values, text cleaning and error cells', () async {
      final temp = _tempDir();
      const sst =
          '<?xml version="1.0" encoding="UTF-8"?>'
          '<x:sst xmlns:x="$nsMain">'
          '<x:si><x:t>Date</x:t></x:si>'
          '<x:si><x:r><x:t>Empl</x:t></x:r><x:r><x:t>oyee</x:t></x:r>'
          '<x:rPh sb="0" eb="1"><x:t>PHONETIC</x:t></x:rPh></x:si>'
          '<x:si><x:t>Status</x:t></x:si>'
          '<x:si><x:t>Amount</x:t></x:si>'
          '<x:si><x:t xml:space="preserve">  Ramin Əhmədov​ </x:t></x:si>'
          '</x:sst>';
      const sheet =
          '<?xml version="1.0" encoding="UTF-8"?>'
          '<x:worksheet xmlns:x="$nsMain"><x:sheetData>'
          '<x:row><x:c t="s"><x:v>0</x:v></x:c><x:c t="s"><x:v>1</x:v></x:c>'
          '<x:c t="s"><x:v>2</x:v></x:c><x:c t="s"><x:v>3</x:v></x:c></x:row>'
          // Row 2: no r attributes; NBSP and zero-width in the name.
          '<x:row><x:c t="inlineStr"><x:is><x:t>2026-12-02</x:t></x:is></x:c>'
          '<x:c t="s"><x:v>4</x:v></x:c>'
          '<x:c t="inlineStr"><x:is><x:t>Approved</x:t></x:is></x:c>'
          '<x:c><x:v>10.5</x:v></x:c></x:row>'
          // Row 3: formula with cached string and number values.
          '<x:row r="3"><x:c r="A3" t="str"><x:f>TEXT(1,"x")</x:f>'
          '<x:v>2026-12-02</x:v></x:c>'
          '<x:c r="B3" t="inlineStr"><x:is><x:t>Nigar Əliyeva</x:t></x:is></x:c>'
          '<x:c r="C3" t="inlineStr"><x:is><x:t>Approved</x:t></x:is></x:c>'
          '<x:c r="D3"><x:f>1+1</x:f><x:v>2</x:v></x:c></x:row>'
          // Row 4: error cell in the amount column.
          '<x:row r="4"><x:c r="A4" t="inlineStr"><x:is><x:t>2026-12-02</x:t></x:is></x:c>'
          '<x:c r="B4" t="inlineStr"><x:is><x:t>Nigar Əliyeva</x:t></x:is></x:c>'
          '<x:c r="C4" t="inlineStr"><x:is><x:t>Approved</x:t></x:is></x:c>'
          '<x:c r="D4" t="e"><x:v>#N/A</x:v></x:c></x:row>'
          // Row 5: shared formula without a cached value in the name column.
          '<x:row r="5"><x:c r="A5" t="inlineStr"><x:is><x:t>2026-12-02</x:t></x:is></x:c>'
          '<x:c r="B5"><x:f t="shared" si="0"/></x:c>'
          '<x:c r="C5" t="inlineStr"><x:is><x:t>Approved</x:t></x:is></x:c>'
          '<x:c r="D5"><x:v>7</x:v></x:c></x:row>'
          // Row 6: boolean in the date column.
          '<x:row r="6"><x:c r="A6" t="b"><x:v>1</x:v></x:c>'
          '<x:c r="B6" t="inlineStr"><x:is><x:t>Nigar Əliyeva</x:t></x:is></x:c>'
          '<x:c r="C6" t="inlineStr"><x:is><x:t>Approved</x:t></x:is></x:c>'
          '<x:c r="D6"><x:v>1</x:v></x:c></x:row>'
          // Row 7: a "Cəmi:" label in column A marks a total row.
          '<x:row r="7"><x:c r="A7" t="inlineStr"><x:is><x:t>Cəmi:</x:t></x:is></x:c>'
          '<x:c r="D7"><x:v>19.5</x:v></x:c></x:row>'
          '</x:sheetData></x:worksheet>';
      final reading = _ok(
        await readSynthetic(temp, [
          (name: 'Data', state: null, xml: sheet),
        ], sharedStringsXml: sst),
      );
      final day = reading.day;
      expect(reading.headerRow, 1);
      final r2 = _row(day, 2);
      expect(r2.employeeName, 'Ramin Əhmədov');
      expect(r2.amount, Money.fromMinorUnits(1050));
      expect(r2.date, _runDate);
      final r3 = _row(day, 3);
      expect(r3.date, _runDate);
      expect(r3.amount, Money.fromMinorUnits(200));
      expect(r3.hasUncachedFormula, isFalse);
      final r4 = _row(day, 4);
      expect(r4.kind, RowKind.invalidStructure);
      expect(r4.location, CellLocation(sheet: 'Data', row: 4, column: 'D'));
      final r5 = _row(day, 5);
      expect(r5.kind, RowKind.data);
      expect(r5.hasUncachedFormula, isTrue);
      expect(r5.employeeName, isNull);
      final r6 = _row(day, 6);
      expect(r6.kind, RowKind.invalidStructure);
      expect(r6.location.column, 'A');
      final r7 = _row(day, 7);
      expect(r7.kind, RowKind.totalOrSubtotal);
      expect(r7.amount, Money.fromMinorUnits(1950));
    });

    test(
      'the first visible sheet is used; no visible sheet is refused',
      () async {
        final temp = _tempDir();
        final data = worksheet(
          '<sheetData>${header()}'
          '${dataRow(2, '2026-12-02', 'Nigar Əliyeva', 'Approved', '5')}'
          '</sheetData>',
        );
        final reading = _ok(
          await readSynthetic(temp, [
            (name: 'Gizli', state: 'hidden', xml: data),
            (name: 'Əsas', state: 'visible', xml: data),
          ]),
        );
        expect(reading.sheetName, 'Əsas');
        expect(reading.day.structuralFlags.hiddenSheets, ['Gizli']);

        final temp2 = _tempDir();
        final error = _err(
          await readSynthetic(temp2, [
            (name: 'Gizli', state: 'hidden', xml: data),
          ]),
        );
        expect(
          (error as UnrecognizedLayoutFailure).problem,
          LayoutProblem.noVisibleSheet,
        );
      },
    );

    test('date1904 workbooks convert serials from 1904-01-01', () async {
      final temp = _tempDir();
      final xml = worksheet(
        '<sheetData>${header()}<row r="2">${nc('A2', '44896')}'
        '${inl('B2', 'Nigar Əliyeva')}${inl('C2', 'Approved')}'
        '${nc('D2', '5')}</row></sheetData>',
      );
      final day = _ok(
        await readSynthetic(temp, [
          (name: 'S', state: null, xml: xml),
        ], workbookPr: '<workbookPr date1904="1"/>'),
      ).day;
      expect(day.rows.single.date, _runDate);
    });

    test('zeroHeight hides every row not explicitly shown; title merges '
        'above the header are not data merges', () async {
      final temp = _tempDir();
      final xml = worksheet(
        '<sheetFormatPr defaultRowHeight="15" zeroHeight="1"/>'
        '<sheetData><row r="1">${inl('A1', 'Hesabat')}</row>'
        '${header(row: 2).replaceFirst('<row r="2">', '<row r="2" hidden="0">')}'
        '${dataRow(3, '2026-12-02', 'Nigar Əliyeva', 'Approved', '5')}'
        '</sheetData><mergeCells count="1"><mergeCell ref="A1:D1"/></mergeCells>',
      );
      final day = _ok(
        await readSynthetic(temp, [(name: 'S', state: null, xml: xml)]),
      ).day;
      expect(day.structuralFlags.hiddenRows, [1, 3]);
      expect(day.structuralFlags.mergedCellsInData, isFalse);
    });
  });
}
