import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/generate_fixtures.dart';
import '../../tool/guard_data_files.dart';

/// S17: the mock and hostile spreadsheet corpus is complete, fresh (equal to
/// what the generator builds now), stays inside `test/fixtures/`, and each
/// file really carries the trait it is named after.
void main() {
  const expected = <String>[
    'finsoft_mock_basic.xlsx',
    'finsoft_mock_edge_cases.xlsx',
    'finsoft_mock_hidden_and_filter.xlsx',
    'finsoft_mock_uncached_formula.xlsx',
    'finsoft_mock_unrecognized_headers.xlsx',
    'finsoft_mock_no_status_col.xlsx',
    'finsoft_mock_formula_injection.xlsx',
    'finsoft_mock_status_variants.xlsx',
    'finsoft_mock_datetime_and_serial.xlsx',
    'finsoft_mock_duplicate_headers.xlsx',
    'employees_import_mock.xlsx',
    'hostile_macro.xlsm',
    'hostile_macro_as_xlsx.xlsx',
    'hostile_legacy.xls',
    'hostile_corrupt.xlsx',
    'hostile_encrypted.xlsx',
    'hostile_zip_bomb.xlsx',
    'hostile_external_link.xlsx',
  ];

  // Built once: the zip bomb's CRC covers 200 MiB.
  final built = buildFixtures();
  List<int> fileBytes(String name) =>
      File('$fixtureDir/$name').readAsBytesSync();

  test('the generator builds exactly the expected corpus', () {
    expect(built.keys.toList(), expected);
  });

  test('every fixture exists, is non-empty and is byte-identical to a fresh '
      'build (deterministic, committed output is current)', () {
    for (final name in expected) {
      final file = File('$fixtureDir/$name');
      expect(file.existsSync(), isTrue, reason: name);
      expect(file.lengthSync(), greaterThan(0), reason: name);
      expect(file.readAsBytesSync(), built[name], reason: name);
    }
  });

  test('a second build gives the same bytes', () {
    final again = buildFixtures(includeZipBomb: false);
    for (final MapEntry(:key, :value) in again.entries) {
      expect(value, built[key], reason: key);
    }
  });

  test('guard_data_files accepts every fixture path', () {
    final paths = [for (final n in expected) 'test/fixtures/$n'];
    expect(classifyPaths(paths), isEmpty);
    expect(classifyPaths(['lib/finsoft_mock_basic.xlsx']), hasLength(1));
  });

  test('a README documents every fixture', () {
    final readme = File('$fixtureDir/README.md').readAsStringSync();
    for (final name in expected) {
      expect(readme, contains(name), reason: name);
    }
  });

  group('basic', () {
    test('matches the blueprint reference CSV row for row', () {
      final cells = _sheetCells(fileBytes('finsoft_mock_basic.xlsx'));
      const csv = [
        ['Date', 'Employee', 'Status', 'Amount'],
        ['2026-12-02', 'nigar. aliyeva', 'Approved', '1520.5'],
        ['2026-12-02', 'nigar. aliyeva', 'Approved', '1900'],
        ['2026-12-02', 'elchin. huseynov', 'Approved', '1200'],
        ['2026-12-02', 'elchin. huseynov', 'Approved', '900'],
        ['2026-12-02', 'gunel. gasimova', 'Approved', '2100'],
        ['2026-12-02', 'ilkin. rzayev', 'Approved', '950'],
        ['2026-12-02', 'ramin. ahmadov', 'Cancelled', '400'],
        ['2026-12-02', 'aysel. mammadova', 'Approved', '300'],
        ['2026-12-01', 'tural. guliyev', 'Approved', '500'],
      ];
      for (var r = 0; r < csv.length; r++) {
        for (var c = 0; c < 4; c++) {
          expect(
            cells['${'ABCD'[c]}${r + 1}'],
            csv[r][c],
            reason: 'row ${r + 1}',
          );
        }
      }
      expect(cells.keys.where((k) => k.endsWith('11')), isEmpty);
    });
  });

  group('structure traits', () {
    test('hidden sheet, hidden row and column, autoFilter, merged cells', () {
      final zip = _readZip(fileBytes('finsoft_mock_hidden_and_filter.xlsx'));
      final workbook = utf8.decode(zip['xl/workbook.xml']!);
      expect(workbook, contains('state="hidden"'));
      expect(workbook, contains('state="veryHidden"'));
      final sheet = utf8.decode(zip['xl/worksheets/sheet1.xml']!);
      expect(sheet, contains('hidden="1"'));
      expect(sheet, contains('<col min="5" max="5"'));
      expect(sheet, contains('<autoFilter ref='));
      expect(sheet, contains('<mergeCell ref='));
    });

    test('uncached formula has <f> and no cached <v>', () {
      final zip = _readZip(fileBytes('finsoft_mock_uncached_formula.xlsx'));
      final sheet = utf8.decode(zip['xl/worksheets/sheet1.xml']!);
      expect(sheet, contains('<c r="D4"><f>SUM(D2:D3)</f></c>'));
    });

    test('formula injection text is a string cell, never a formula', () {
      final zip = _readZip(fileBytes('finsoft_mock_formula_injection.xlsx'));
      final sheet = utf8.decode(zip['xl/worksheets/sheet1.xml']!);
      expect(sheet, isNot(contains('<f>')));
      final cells = _sheetCells(
        fileBytes('finsoft_mock_formula_injection.xlsx'),
      );
      expect(cells.values, contains("=CMD|' /C calc'!A0"));
    });

    test('status variants, serial dates and duplicate headers', () {
      final status = _sheetCells(
        fileBytes('finsoft_mock_status_variants.xlsx'),
      );
      expect(status.values, containsAll(['APPROVED', ' Approved ', 'pending']));
      final dates = _sheetCells(
        fileBytes('finsoft_mock_datetime_and_serial.xlsx'),
      );
      expect(dates['A2'], '46358'); // 2026-12-02
      expect(dates['A3'], '46358.75'); // 2026-12-02 18:00
      expect(dates.values, contains('02.12.2026'));
      final dup = _sheetCells(fileBytes('finsoft_mock_duplicate_headers.xlsx'));
      expect([dup['D1'], dup['E1']], ['Amount', 'Amount']);
    });

    test('unrecognized headers and missing status column', () {
      final unknown = _sheetCells(
        fileBytes('finsoft_mock_unrecognized_headers.xlsx'),
      );
      expect(unknown.values, isNot(contains('Employee')));
      final noStatus = _sheetCells(
        fileBytes('finsoft_mock_no_status_col.xlsx'),
      );
      expect(
        [noStatus['A1'], noStatus['B1'], noStatus['C1']],
        ['Date', 'Employee', 'Amount'],
      );
      expect(noStatus.values, isNot(contains('Status')));
    });
  });

  group('hostile', () {
    test('macro files carry xl/vbaProject.bin', () {
      for (final name in ['hostile_macro.xlsm', 'hostile_macro_as_xlsx.xlsx']) {
        expect(_readZip(fileBytes(name)), contains('xl/vbaProject.bin'));
      }
    });

    test('external link part is present', () {
      expect(
        _readZip(fileBytes('hostile_external_link.xlsx')),
        contains('xl/externalLinks/externalLink1.xml'),
      );
    });

    test('legacy and encrypted files are OLE compound files, not zips', () {
      const ole = [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1];
      for (final name in ['hostile_legacy.xls', 'hostile_encrypted.xlsx']) {
        expect(fileBytes(name).take(8), ole, reason: name);
      }
      final utf16 = [
        for (final unit in 'EncryptedPackage'.codeUnits) ...[unit, 0],
      ];
      expect(
        _indexOf(fileBytes('hostile_encrypted.xlsx'), utf16),
        greaterThan(0),
      );
    });

    test('corrupt file starts like a zip but has no central directory', () {
      final bytes = fileBytes('hostile_corrupt.xlsx');
      expect(bytes.take(4), [0x50, 0x4B, 0x03, 0x04]);
      expect(() => _readZip(bytes), throwsFormatException);
    });

    test(
      'zip bomb is small on disk and really inflates past 200 MiB',
      () async {
        final bytes = fileBytes('hostile_zip_bomb.xlsx');
        expect(bytes.length, lessThan(1024 * 1024));
        final entries = _centralDirectory(bytes);
        final bomb = entries.singleWhere((e) => e.method == 8);
        expect(bomb.uncompressedSize, greaterThanOrEqualTo(200 * 1024 * 1024));
        expect(bomb.uncompressedSize ~/ bomb.compressedSize, greaterThan(500));

        var inflated = 0;
        final sink = ZLibDecoder(
          raw: true,
        ).startChunkedConversion(_CountingSink((n) => inflated += n));
        sink
          ..add(
            bytes.sublist(bomb.dataStart, bomb.dataStart + bomb.compressedSize),
          )
          ..close();
        expect(inflated, bomb.uncompressedSize);
      },
    );
  });
}

final class _CountingSink implements Sink<List<int>> {
  _CountingSink(this.onBytes);
  final void Function(int) onBytes;
  @override
  void add(List<int> data) => onBytes(data.length);
  @override
  void close() {}
}

int _indexOf(List<int> haystack, List<int> needle) {
  outer:
  for (var i = 0; i <= haystack.length - needle.length; i++) {
    for (var j = 0; j < needle.length; j++) {
      if (haystack[i + j] != needle[j]) continue outer;
    }
    return i;
  }
  return -1;
}

typedef _Entry = ({
  String name,
  int method,
  int compressedSize,
  int uncompressedSize,
  int dataStart,
});

int _u16(List<int> b, int o) => b[o] | (b[o + 1] << 8);
int _u32(List<int> b, int o) => _u16(b, o) | (_u16(b, o + 2) << 16);

/// Minimal reader for the test only: end record, central directory, local
/// headers. Throws [FormatException] when there is no end record.
List<_Entry> _centralDirectory(List<int> b) {
  var eocd = -1;
  for (var i = b.length - 22; i >= 0; i--) {
    if (_u32(b, i) == 0x06054b50) {
      eocd = i;
      break;
    }
  }
  if (eocd < 0) throw const FormatException('no end of central directory');
  final count = _u16(b, eocd + 10);
  var o = _u32(b, eocd + 16);
  final entries = <_Entry>[];
  for (var i = 0; i < count; i++) {
    final nameLen = _u16(b, o + 28);
    final extraLen = _u16(b, o + 30);
    final commentLen = _u16(b, o + 32);
    final local = _u32(b, o + 42);
    entries.add((
      name: utf8.decode(b.sublist(o + 46, o + 46 + nameLen)),
      method: _u16(b, o + 10),
      compressedSize: _u32(b, o + 20),
      uncompressedSize: _u32(b, o + 24),
      dataStart: local + 30 + _u16(b, local + 26) + _u16(b, local + 28),
    ));
    o += 46 + nameLen + extraLen + commentLen;
  }
  return entries;
}

Map<String, List<int>> _readZip(List<int> b) => {
  for (final e in _centralDirectory(b))
    e.name: e.method == 0
        ? b.sublist(e.dataStart, e.dataStart + e.compressedSize)
        : ZLibDecoder(
            raw: true,
          ).convert(b.sublist(e.dataStart, e.dataStart + e.compressedSize)),
};

/// Cell reference -> text of the first sheet: shared strings, inline strings
/// and raw `<v>` numbers. Good enough for the generator's own output.
Map<String, String> _sheetCells(List<int> xlsx) {
  final zip = _readZip(xlsx);
  String unescape(String s) => s
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAll('&amp;', '&');
  final shared = <String>[];
  final sst = zip['xl/sharedStrings.xml'];
  if (sst != null) {
    for (final m in RegExp(
      r'<si><t(?: xml:space="preserve")?>(.*?)</t></si>',
    ).allMatches(utf8.decode(sst))) {
      shared.add(unescape(m.group(1)!));
    }
  }
  final sheet = utf8.decode(zip['xl/worksheets/sheet1.xml']!);
  final cells = <String, String>{};
  for (final m in RegExp(
    r'<c r="([A-Z]+\d+)"([^>]*)>(.*?)</c>',
  ).allMatches(sheet)) {
    final attrs = m.group(2)!;
    final body = m.group(3)!;
    final v = RegExp('<v>(.*?)</v>').firstMatch(body)?.group(1);
    final inline = RegExp(
      r'<is><t(?: xml:space="preserve")?>(.*?)</t></is>',
    ).firstMatch(body)?.group(1);
    if (attrs.contains('t="s"') && v != null) {
      cells[m.group(1)!] = shared[int.parse(v)];
    } else if (inline != null) {
      cells[m.group(1)!] = unescape(inline);
    } else if (v != null) {
      cells[m.group(1)!] = v;
    }
  }
  return cells;
}
