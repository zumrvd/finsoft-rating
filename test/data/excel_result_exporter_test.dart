import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:finsoft_rating/app/export_labels_l10n.dart';
import 'package:finsoft_rating/application/ports/app_failure.dart';
import 'package:finsoft_rating/application/ports/clock.dart';
import 'package:finsoft_rating/application/ports/parser_profile.dart';
import 'package:finsoft_rating/application/ports/result_exporter.dart';
import 'package:finsoft_rating/data/excel/excel_output_reader_verifier.dart';
import 'package:finsoft_rating/data/excel/excel_result_exporter.dart';
import 'package:finsoft_rating/data/excel/excel_sales_source.dart';
import 'package:finsoft_rating/data/excel/export_workbook.dart';
import 'package:finsoft_rating/data/excel/xlsx_container_inspector.dart';
import 'package:finsoft_rating/data/excel/xlsx_workbook_reader.dart';
import 'package:finsoft_rating/data/files/local_file_store.dart';
import 'package:finsoft_rating/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rating_core/rating_core.dart';

import 'xlsx_test_builder.dart';

final class _FixedClock implements Clock {
  @override
  DateTime nowUtc() => DateTime.utc(2026, 12, 2, 9);
}

// Every workbook text comes from app_az.arb (D-036); the golden file still
// locks the exact values (D-035).
final AppLocalizations _l10n = lookupAppLocalizations(const Locale('az'));
final ExportLabels _labels = exportLabelsFrom(_l10n);
final String _ratingSheet = _l10n.exportRatingSheetName;
final String _checkSheet = _l10n.exportCheckSheetName;
String _fileName(String suffix) => '${_l10n.exportFileNamePrefix}_$suffix';

const String _goldenPath = 'test/fixtures/golden_rating_2026_12_02.xlsx';
const String _sourceSha =
    '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
final LocalDate _runDate = LocalDate(2026, 12, 2);
const List<ExportNote> _notes = [
  ExportNote(title: 'Ad uyğunlaşdırması', reason: 'Qısa ad təsdiqləndi'),
];

Directory _tempDir() {
  final dir = Directory.systemTemp.createTempSync('finsoft_s20_');
  addTearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });
  return dir;
}

const List<(String, String)> _roster = [
  ('emp-01', 'nigar. aliyeva'),
  ('emp-02', 'elchin. huseynov'),
  ('emp-03', 'gunel. gasimova'),
  ('emp-04', 'ilkin. rzayev'),
  ('emp-05', 'aysel. mammadova'),
  ('emp-06', 'tural. guliyev'),
  ('emp-07', 'chinare. babayeva'),
  ('emp-08', 'ramin. ahmadov'),
  ('emp-09', 'shafa. nabiyeva'),
  ('emp-10', 'ulvi. jafarov'),
  ('emp-11', 'leyla. isgenderova'),
  ('emp-12', 'orkhan. hasanov'),
];

/// The blueprint mock ranking, read from the S17 fixture by the S19 reader.
/// With [fullRoster] false, `aysel. mammadova` is left out of the roster, so
/// row 8 stays unresolved and the ranking cannot be exported.
Future<RankingResult> _blueprintRanking({bool fullRoster = true}) async {
  final temp = _tempDir();
  final profile = ParserProfile.defaultMockProfile();
  final read = await ExcelSalesSource(LocalFileStore(_FixedClock())).readDay(
    sourcePath: 'test/fixtures/finsoft_mock_basic.xlsx',
    profile: profile,
    selectedDate: _runDate,
    tempRootDir: temp.path,
  );
  final day = switch (read) {
    Ok(:final value) => value.day,
    Err(:final error) => fail('read failed: $error'),
  };
  return buildRanking(
    day,
    RosterSnapshot(
      employees: [
        for (final (id, name) in _roster)
          if (fullRoster || id != 'emp-05')
            Employee(id: id, fullName: name, isActive: true),
      ],
    ),
    RatingSettings(
      approvedStatuses: profile.approvedStatuses,
      excludedStatuses: profile.excludedStatuses,
    ),
  );
}

/// A ranking whose roster names start with formula characters.
RankingResult _injectionRanking() {
  final names = ['=1+1', '-Test', '@SUM(A1:A9)', '+CMD'];
  final employees = [
    for (var i = 0; i < names.length; i++)
      Employee(id: 'e$i', fullName: names[i], isActive: true),
  ];
  final rows = [
    for (var i = 0; i < names.length; i++)
      RawSaleRow(
        rowIndex: i + 2,
        location: CellLocation(sheet: 'S', row: i + 2),
        kind: RowKind.data,
        date: _runDate,
        employeeName: names[i],
        status: 'approved',
        amount: Money.fromMinorUnits((i + 1) * 1001),
      ),
  ];
  final ranking = buildRanking(
    DayInput(selectedDate: _runDate, rows: rows),
    RosterSnapshot(employees: employees),
    RatingSettings(),
  );
  expect(ranking.canExport, isTrue);
  return ranking;
}

ExportRequest _request(
  RankingResult ranking,
  Directory out, {
  int versionNo = 1,
  ExportLabels? labels,
  bool includeCheckSheet = true,
}) => ExportRequest(
  ranking: ranking,
  versionNo: versionNo,
  sourceSha256: _sourceSha,
  outputDir: out.path,
  labels: labels ?? _labels,
  includeCheckSheet: includeCheckSheet,
  notes: _notes,
);

ExportResult _ok(Result<ExportResult, AppFailure> r) => switch (r) {
  Ok(:final value) => value,
  Err(:final error) => fail('expected Ok, got $error'),
};

ExportFailure _err(Result<ExportResult, AppFailure> r) => switch (r) {
  Ok() => fail('expected Err'),
  Err(:final error) => error as ExportFailure,
};

/// Parsed view of a workbook: sheet name -> row -> column -> cell.
typedef _Book = Map<String, Map<int, Map<int, XlsxCell>>>;

Map<String, Uint8List> _parts(String path) {
  final parts = readVerifiedXlsxParts(
    path,
    const ExcelGateConfig(),
    (n) => n.endsWith('.xml') || n.endsWith('.rels'),
  );
  expect(parts.code, isNull, reason: parts.detailCode);
  return parts.parts;
}

_Book _parse(String path) {
  final parts = _parts(path);
  final info = readWorkbookInfo(parts);
  final shared = info.sharedStringsPart == null
      ? const <String>[]
      : readSharedStrings(parts[info.sharedStringsPart]!);
  return {
    for (final s in info.sheets)
      s.name: {
        for (final MapEntry(key: r, value: cells) in readSheet(
          parts[s.partName]!,
          shared,
        ).rows.entries)
          r: Map.of(cells),
      },
  };
}

final RegExp _formulaTag = RegExp(r'<([A-Za-z0-9_]+:)?f[\s/>]');

void _expectNoFormulaAnywhere(String path) {
  for (final MapEntry(:key, :value) in _parts(path).entries) {
    expect(_formulaTag.hasMatch(utf8.decode(value)), isFalse, reason: key);
  }
}

Future<void> _maybeUpdateGolden(String exportedPath) async {
  if (Platform.environment['UPDATE_GOLDENS'] == '1') {
    File(exportedPath).copySync(_goldenPath);
  }
}

void main() {
  group('ExcelResultExporter', () {
    test('the blueprint ranking exports, verifies, has zero <f> and matches '
        'the golden workbook', () async {
      final ranking = await _blueprintRanking();
      expect(ranking.canExport, isTrue);
      final out = _tempDir();
      final result = _ok(
        await ExcelResultExporter().export(_request(ranking, out)),
      );
      await _maybeUpdateGolden(result.path);

      expect(result.fileName, _fileName('2026-12-02.xlsx'));
      expect(result.path, p.join(out.path, _fileName('2026-12-02.xlsx')));
      final bytes = File(result.path).readAsBytesSync();
      expect(result.sha256, sha256.convert(bytes).toString());
      expect(result.byteSize, bytes.length);
      expect(out.listSync().map((e) => p.basename(e.path)), [
        _fileName('2026-12-02.xlsx'),
      ]);
      _expectNoFormulaAnywhere(result.path);
      expect(verifyExportedWorkbook(result.path, _model(ranking, out)), isNull);

      final book = _parse(result.path);
      expect(book.keys, [_ratingSheet, _checkSheet]);
      final sheet = book[_ratingSheet]!;
      String text(int r, int c) => sheet[r]![c]!.value;
      expect(text(1, 1), _l10n.exportTitle);
      expect(text(1, 3), _l10n.exportDateLabel);
      expect(text(1, 4), '02.12.2026');
      expect(
        [for (var c = 1; c <= 4; c++) text(2, c)],
        [
          _l10n.exportColRank,
          _l10n.exportColEmployee,
          _l10n.exportColSalesCount,
          _l10n.exportColAmount,
        ],
      );
      expect(
        [for (var c = 1; c <= 4; c++) text(3, c)],
        ['1', 'nigar. aliyeva', '2', '3420.50'],
      );
      expect(text(4, 1), '2');
      expect(text(5, 1), '2');
      expect(text(6, 1), '4');
      expect(sheet.keys.length, 2 + 12 + 1);
      expect(
        [text(15, 1), text(15, 3), text(15, 4)],
        [_l10n.exportTotalLabel, '7', '8870.50'],
      );
      expect(sheet[15]![2], isNull);

      final ratingXml = utf8.decode(
        _parts(result.path)['xl/worksheets/sheet1.xml']!,
      );
      expect(ratingXml, contains('state="frozen"'));
      expect(ratingXml, contains('paperSize="9"'));
      expect(ratingXml, contains('<cols>'));

      final check = book[_checkSheet]!;
      final checkValues = {
        for (final row in check.values)
          if (row[1] != null && row[2] != null) row[1]!.value: row[2]!.value,
      };
      expect(checkValues[_l10n.exportCheckRunDate], '02.12.2026');
      expect(checkValues[_l10n.exportCheckRunVersion], '1');
      expect(checkValues[_l10n.exportCheckRowsRead], '9');
      expect(checkValues[_l10n.exportCheckApproved], '7');
      expect(checkValues[_l10n.exportCheckExcludedStatus], '1');
      expect(checkValues[_l10n.exportCheckExcludedDate], '1');
      expect(checkValues[_l10n.exportCheckGrandTotal], '8870.50');
      expect(checkValues[_l10n.exportCheckSourceSha256], _sourceSha);
      expect(checkValues['cancelled'], '1');
      expect(checkValues['Ad uyğunlaşdırması'], 'Qısa ad təsdiqləndi');

      // Golden: same sheets, cells (type, value, style) and parts.
      final golden = _parse(_goldenPath);
      expect(book.keys, golden.keys);
      for (final name in golden.keys) {
        final a = book[name]!;
        final g = golden[name]!;
        expect(a.keys, g.keys, reason: name);
        for (final r in g.keys) {
          expect(a[r]!.keys, g[r]!.keys, reason: '$name row $r');
          for (final c in g[r]!.keys) {
            final x = a[r]![c]!;
            final y = g[r]![c]!;
            expect(
              (x.type, x.value, x.style),
              (y.type, y.value, y.style),
              reason: '$name ${columnLetters(c)}$r',
            );
          }
        }
      }
      final exportedParts = _parts(result.path);
      final goldenParts = _parts(_goldenPath);
      expect(exportedParts.keys.toSet(), goldenParts.keys.toSet());
      for (final key in goldenParts.keys) {
        expect(
          utf8.decode(exportedParts[key]!),
          utf8.decode(goldenParts[key]!),
          reason: key,
        );
      }
    });

    test('naming: v1, v2, and a taken name gets _2 without touching the '
        'first file', () async {
      final ranking = await _blueprintRanking();
      final out = _tempDir();
      final exporter = ExcelResultExporter();
      final first = _ok(await exporter.export(_request(ranking, out)));
      expect(first.fileName, _fileName('2026-12-02.xlsx'));
      final firstSha = sha256
          .convert(File(first.path).readAsBytesSync())
          .toString();

      final v2 = _ok(
        await exporter.export(_request(ranking, out, versionNo: 2)),
      );
      expect(v2.fileName, _fileName('2026-12-02_v2.xlsx'));

      final again = _ok(await exporter.export(_request(ranking, out)));
      expect(again.fileName, _fileName('2026-12-02_2.xlsx'));
      final third = _ok(await exporter.export(_request(ranking, out)));
      expect(third.fileName, _fileName('2026-12-02_3.xlsx'));
      expect(
        sha256.convert(File(first.path).readAsBytesSync()).toString(),
        firstSha,
      );
      expect(out.listSync().map((e) => p.basename(e.path)).toSet(), {
        _fileName('2026-12-02.xlsx'),
        _fileName('2026-12-02_v2.xlsx'),
        _fileName('2026-12-02_2.xlsx'),
        _fileName('2026-12-02_3.xlsx'),
      });

      expect(
        p.basename(
          resolveNonOverwritingPath(
            out.path,
            _l10n.exportFileNamePrefix,
            _runDate,
            7,
          ),
        ),
        _fileName('2026-12-02_v7.xlsx'),
      );
      File(
        p.join(out.path, _fileName('2026-12-02_v7.xlsx')),
      ).writeAsStringSync('x');
      expect(
        p.basename(
          resolveNonOverwritingPath(
            out.path,
            _l10n.exportFileNamePrefix,
            _runDate,
            7,
          ),
        ),
        _fileName('2026-12-02_v7_2.xlsx'),
      );
    });

    test('cell types: money and counts numeric with their styles, text '
        'everywhere else', () async {
      final ranking = await _blueprintRanking();
      final out = _tempDir();
      final result = _ok(
        await ExcelResultExporter().export(_request(ranking, out)),
      );
      final sheet = _parse(result.path)[_ratingSheet]!;
      for (var r = 3; r <= 14; r++) {
        final row = sheet[r]!;
        expect(row[1]!.type, XlsxCellType.number);
        expect(row[1]!.style, ExportStyle.count);
        expect(row[2]!.type, XlsxCellType.text);
        expect(row[2]!.style, ExportStyle.text);
        expect(row[3]!.type, XlsxCellType.number);
        expect(row[3]!.style, ExportStyle.count);
        expect(row[4]!.type, XlsxCellType.number);
        expect(row[4]!.style, ExportStyle.money);
      }
      final total = sheet[15]!;
      expect(total[1]!.type, XlsxCellType.text);
      expect(total[3]!.style, ExportStyle.boldCount);
      expect(total[4]!.style, ExportStyle.boldMoney);
      for (final row in [sheet[1]!, sheet[2]!]) {
        expect(row.values.every((c) => c.type == XlsxCellType.text), isTrue);
      }
      final styles = utf8.decode(_parts(result.path)['xl/styles.xml']!);
      expect(styles, contains('numFmtId="4"'));
      expect(styles, contains('numFmtId="1"'));
    });

    test('formula-injection names stay literal inline text and read back '
        'exactly', () async {
      final ranking = _injectionRanking();
      final out = _tempDir();
      final result = _ok(
        await ExcelResultExporter().export(_request(ranking, out)),
      );
      _expectNoFormulaAnywhere(result.path);
      final sheet = _parse(result.path)[_ratingSheet]!;
      final names = [for (var r = 3; r < 3 + 4; r++) sheet[r]![2]!];
      expect(names.every((c) => c.type == XlsxCellType.text), isTrue);
      expect(names.map((c) => c.value).toSet(), {
        '=1+1',
        '-Test',
        '@SUM(A1:A9)',
        '+CMD',
      });
      final xml = utf8.decode(_parts(result.path)['xl/worksheets/sheet1.xml']!);
      expect(xml, contains('t="inlineStr"><is><t>=1+1</t></is>'));
      expect(xml, contains('<t>@SUM(A1:A9)</t>'));
    });

    test('a tampered read-back fails closed with roundTripMismatch and '
        'leaves no file', () async {
      final ranking = await _blueprintRanking();
      final out = _tempDir();
      // Rewrites the temp file as a valid workbook whose first amount is off
      // by one cent, then runs the real verifier on it.
      String? tamper(String path, ExportWorkbook expected) {
        final shifted = _shiftFirstAmount(expected);
        File(path).writeAsBytesSync(encodeExportWorkbook(shifted));
        return verifyExportedWorkbook(path, expected);
      }

      final error = _err(
        await ExcelResultExporter(
          verifier: tamper,
        ).export(_request(ranking, out)),
      );
      expect(error.code, ExportFailureCode.roundTripMismatch);
      expect(error.detailCode, isNotNull);
      expect(out.listSync(), isEmpty);
    });

    test('a corrupted temp file fails closed too', () async {
      final ranking = await _blueprintRanking();
      final out = _tempDir();
      String? corrupt(String path, ExportWorkbook expected) {
        final bytes = File(path).readAsBytesSync();
        bytes[bytes.length ~/ 2] ^= 0xFF;
        File(path).writeAsBytesSync(bytes);
        return verifyExportedWorkbook(path, expected);
      }

      final error = _err(
        await ExcelResultExporter(
          verifier: corrupt,
        ).export(_request(ranking, out)),
      );
      expect(error.code, ExportFailureCode.roundTripMismatch);
      expect(out.listSync(), isEmpty);
    });

    test('a ranking that cannot be exported writes nothing', () async {
      final ranking = await _blueprintRanking(fullRoster: false);
      expect(ranking.canExport, isFalse);
      final out = _tempDir();
      final error = _err(
        await ExcelResultExporter().export(_request(ranking, out)),
      );
      expect(error.code, ExportFailureCode.notExportable);
      expect(out.listSync(), isEmpty);
    });

    test('bad labels, version, hash and folder are refused', () async {
      final ranking = await _blueprintRanking();
      final out = _tempDir();
      final exporter = ExcelResultExporter();
      final d = _labels;
      ExportLabels withSheets(String rating, String check, {String? prefix}) =>
          ExportLabels(
            ratingSheetName: rating,
            checkSheetName: check,
            title: d.title,
            dateLabel: d.dateLabel,
            colRank: d.colRank,
            colEmployee: d.colEmployee,
            colSalesCount: d.colSalesCount,
            colAmount: d.colAmount,
            totalLabel: d.totalLabel,
            checkMetricHeader: d.checkMetricHeader,
            checkValueHeader: d.checkValueHeader,
            checkRunDate: d.checkRunDate,
            checkRunVersion: d.checkRunVersion,
            checkRowsRead: d.checkRowsRead,
            checkApproved: d.checkApproved,
            checkExcludedStatus: d.checkExcludedStatus,
            checkExcludedDate: d.checkExcludedDate,
            checkExcludedUser: d.checkExcludedUser,
            checkBlank: d.checkBlank,
            checkRejected: d.checkRejected,
            checkTotalRows: d.checkTotalRows,
            checkGrandTotal: d.checkGrandTotal,
            checkUserExcludedAmount: d.checkUserExcludedAmount,
            checkSourceSha256: d.checkSourceSha256,
            checkStatusBreakdown: d.checkStatusBreakdown,
            checkNotes: d.checkNotes,
            fileNamePrefix: prefix ?? d.fileNamePrefix,
          );
      for (final labels in [
        withSheets('', _checkSheet),
        withSheets(_ratingSheet, _ratingSheet.toLowerCase()),
        withSheets('Rey[tinq]', _checkSheet),
        withSheets('R' * 32, _checkSheet),
        withSheets(_ratingSheet, _checkSheet, prefix: ''),
        withSheets(_ratingSheet, _checkSheet, prefix: '..'),
        withSheets(_ratingSheet, _checkSheet, prefix: r'a\b'),
        withSheets(_ratingSheet, _checkSheet, prefix: 'a:b'),
        withSheets(_ratingSheet, _checkSheet, prefix: ' Rey'),
      ]) {
        final e = _err(
          await exporter.export(_request(ranking, out, labels: labels)),
        );
        expect(e.code, ExportFailureCode.invalidLabels);
      }
      expect(
        _err(await exporter.export(_request(ranking, out, versionNo: 0))).code,
        ExportFailureCode.invalidInput,
      );
      final badSha = ExportRequest(
        ranking: ranking,
        versionNo: 1,
        sourceSha256: 'ABC',
        outputDir: out.path,
        labels: _labels,
      );
      expect(
        _err(await exporter.export(badSha)).code,
        ExportFailureCode.invalidInput,
      );
      final missing = ExportRequest(
        ranking: ranking,
        versionNo: 1,
        sourceSha256: _sourceSha,
        outputDir: p.join(out.path, 'yox'),
        labels: _labels,
      );
      expect(
        _err(await exporter.export(missing)).code,
        ExportFailureCode.outputDirMissing,
      );
      expect(out.listSync(), isEmpty);
    });

    test(
      'without the control sheet only the ranking sheet is written',
      () async {
        final ranking = await _blueprintRanking();
        final out = _tempDir();
        final result = _ok(
          await ExcelResultExporter().export(
            _request(ranking, out, includeCheckSheet: false),
          ),
        );
        expect(_parse(result.path).keys, [_ratingSheet]);
      },
    );
  });

  group('verifyExportedWorkbook', () {
    test('refuses any <f> element even with the right sheet name', () async {
      final ranking = await _blueprintRanking();
      final out = _tempDir();
      final path = p.join(out.path, 'f.xlsx');
      writeTestXlsx(path, [
        (
          name: _ratingSheet,
          state: null,
          xml: worksheet(
            '<sheetData><row r="1"><c r="A1"><f>1+1</f><v>2</v></c></row>'
            '</sheetData>',
          ),
        ),
      ]);
      expect(
        verifyExportedWorkbook(path, _model(ranking, out)),
        'formula_present',
      );
    });

    test('refuses a missing or unreadable file', () async {
      final ranking = await _blueprintRanking();
      final out = _tempDir();
      expect(
        verifyExportedWorkbook(
          p.join(out.path, 'none.xlsx'),
          _model(ranking, out),
        ),
        isNotNull,
      );
    });
  });
}

ExportWorkbook _model(RankingResult ranking, Directory out) =>
    switch (buildExportWorkbook(_request(ranking, out))) {
      Ok(:final value) => value,
      Err(:final error) => fail('model failed: $error'),
    };

/// Same workbook, but the first ranked amount is one cent higher.
ExportWorkbook _shiftFirstAmount(ExportWorkbook w) {
  final sheet = w.sheets.first;
  final rowIndex = w.firstRankRow - 1;
  final row = [...sheet.rows[rowIndex]];
  final amount = row[3]! as ExportNumber;
  final minor = switch (MoneyParser(
    MoneyFormat.plain,
  ).parseText(amount.value)) {
    MoneyParseSuccess(:final value) => value.minorUnits,
    MoneyParseFailure() => fail('bad amount'),
  };
  row[3] = ExportNumber(
    Money.fromMinorUnits(minor + 1).toCanonicalString(),
    amount.style,
  );
  final rows = [...sheet.rows]..[rowIndex] = row;
  return ExportWorkbook(
    sheets: [
      ExportSheet(
        name: sheet.name,
        rows: rows,
        columnWidths: sheet.columnWidths,
        frozenRows: sheet.frozenRows,
      ),
      ...w.sheets.skip(1),
    ],
    rankRows: w.rankRows,
    grandTotalMinor: w.grandTotalMinor,
    firstRankRow: w.firstRankRow,
  );
}
