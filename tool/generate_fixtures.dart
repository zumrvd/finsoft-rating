/// Deterministic generator for the mock and hostile spreadsheet corpus (S17).
///
/// Writes every fixture into `test/fixtures/` (or the folder given as the
/// first argument). Uses no package: OOXML parts are plain strings and the
/// ZIP container is written by hand, which gives exact control over hostile
/// details (macro parts, uncached formulas, hidden sheets, zip bombs). Every
/// ZIP entry has the fixed timestamp 1980-01-01 00:00, normal entries are
/// stored uncompressed, and the zip bomb uses a hand-written deflate stream,
/// so the bytes do not depend on the platform's zlib. All names and amounts
/// are fictional (blueprint mock roster).
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' show BytesBuilder;

/// Folder that holds the generated fixtures (the only place spreadsheets may
/// live, D-012).
const String fixtureDir = 'test/fixtures';

/// Uncompressed size of the zip bomb's padding entry (200 MiB of spaces).
const int zipBombUncompressedBytes = 200 * 1024 * 1024;

/// Builds every fixture in memory, in a fixed order: file name -> bytes.
/// [includeZipBomb] = false skips the slow 200 MiB checksum (tests only).
Map<String, List<int>> buildFixtures({bool includeZipBomb = true}) {
  final basic = _xlsx(_Book([_Sheet('Sheet1', _basicRows)]));
  return <String, List<int>>{
    'finsoft_mock_basic.xlsx': basic,
    'finsoft_mock_edge_cases.xlsx': _xlsx(_edgeCasesBook()),
    'finsoft_mock_hidden_and_filter.xlsx': _xlsx(_hiddenAndFilterBook()),
    'finsoft_mock_uncached_formula.xlsx': _xlsx(
      _Book([
        _Sheet('Sheet1', [
          _header,
          [
            _t('2026-12-02'),
            _t('nigar. aliyeva'),
            _t('Approved'),
            _n('1520.5'),
          ],
          [
            _t('2026-12-02'),
            _t('elchin. huseynov'),
            _t('Approved'),
            _n('1200'),
          ],
          [
            _t('2026-12-02'),
            _t('gunel. gasimova'),
            _t('Approved'),
            const _Formula('SUM(D2:D3)'),
          ],
        ]),
      ]),
    ),
    'finsoft_mock_unrecognized_headers.xlsx': _xlsx(
      _Book([
        _Sheet('Sheet1', [
          [_t('Sənəd №'), _t('Filial'), _t('Kateqoriya'), _t('Say')],
          [_t('S-0001'), _t('Mərkəz'), _t('A'), _n('3')],
          [_t('S-0002'), _t('Mərkəz'), _t('B'), _n('5')],
        ]),
      ]),
    ),
    'finsoft_mock_no_status_col.xlsx': _xlsx(
      _Book([
        _Sheet('Sheet1', [
          [_t('Date'), _t('Employee'), _t('Amount')],
          [_t('2026-12-02'), _t('nigar. aliyeva'), _n('1520.5')],
          [_t('2026-12-02'), _t('elchin. huseynov'), _n('1200')],
          [_t('2026-12-02'), _t('aysel. mammadova'), _n('300')],
        ]),
      ]),
    ),
    'finsoft_mock_formula_injection.xlsx': _xlsx(
      _Book([
        _Sheet('Sheet1', [
          _header,
          [_t('2026-12-02'), _t('nigar. aliyeva'), _t('Approved'), _n('100')],
          [
            _t('2026-12-02'),
            _t("=CMD|' /C calc'!A0"),
            _t('Approved'),
            _n('100'),
          ],
          [_t('2026-12-02'), _t('+1+1'), _t('Approved'), _n('100')],
          [_t('2026-12-02'), _t('-2+3'), _t('Approved'), _n('100')],
          [_t('2026-12-02'), _t('@SUM(1+1)'), _t('Approved'), _n('100')],
        ]),
      ]),
    ),
    'finsoft_mock_status_variants.xlsx': _xlsx(
      _Book([
        _Sheet('Sheet1', [
          _header,
          [_t('2026-12-02'), _t('nigar. aliyeva'), _t('APPROVED'), _n('100')],
          [
            _t('2026-12-02'),
            _t('elchin. huseynov'),
            _t(' Approved '),
            _n('200'),
          ],
          [_t('2026-12-02'), _t('gunel. gasimova'), null, _n('300')],
          [_t('2026-12-02'), _t('ilkin. rzayev'), _t('pending'), _n('400')],
          [_t('2026-12-02'), _t('ramin. ahmadov'), _t('Cancelled'), _n('500')],
          [_t('2026-12-02'), _t('aysel. mammadova'), _t('approved'), _n('600')],
        ]),
      ]),
    ),
    'finsoft_mock_datetime_and_serial.xlsx': _xlsx(
      _Book([
        _Sheet('Sheet1', [
          _header,
          [
            _n('46358', style: _dateStyle), // 2026-12-02
            _t('nigar. aliyeva'),
            _t('Approved'),
            _n('1520.5'),
          ],
          [
            _n('46358.75', style: _dateTimeStyle), // 2026-12-02 18:00
            _t('elchin. huseynov'),
            _t('Approved'),
            _n('1200'),
          ],
          [_t('02.12.2026'), _t('gunel. gasimova'), _t('Approved'), _n('2100')],
          [
            _n('46357', style: _dateStyle), // 2026-12-01
            _t('tural. guliyev'),
            _t('Approved'),
            _n('500'),
          ],
        ]),
      ]),
    ),
    'finsoft_mock_duplicate_headers.xlsx': _xlsx(
      _Book([
        _Sheet('Sheet1', [
          [..._header, _t('Amount')],
          [
            _t('2026-12-02'),
            _t('nigar. aliyeva'),
            _t('Approved'),
            _n('1520.5'),
            _n('1600'),
          ],
          [
            _t('2026-12-02'),
            _t('elchin. huseynov'),
            _t('Approved'),
            _n('1200'),
            _n('1250'),
          ],
        ]),
      ]),
    ),
    'employees_import_mock.xlsx': _xlsx(_employeesImportBook()),
    'hostile_macro.xlsm': _xlsx(
      _Book([_Sheet('Sheet1', _basicRows)], macro: true),
    ),
    'hostile_macro_as_xlsx.xlsx': _xlsx(
      _Book([_Sheet('Sheet1', _basicRows)], macro: true),
    ),
    'hostile_legacy.xls': _oleCompoundFile(['Workbook', 'SummaryInformation']),
    // A real zip start cut off before the central directory.
    'hostile_corrupt.xlsx': basic.sublist(0, basic.length * 6 ~/ 10),
    'hostile_encrypted.xlsx': _oleCompoundFile([
      'EncryptionInfo',
      'EncryptedPackage',
    ]),
    if (includeZipBomb) 'hostile_zip_bomb.xlsx': _zipBomb(),
    'hostile_external_link.xlsx': _xlsx(
      _Book([_Sheet('Sheet1', _basicRows)], externalLink: true),
    ),
  };
}

/// Writes every fixture to [args].first, or to [fixtureDir].
void main(List<String> args) {
  final dir = Directory(args.isEmpty ? fixtureDir : args.first)
    ..createSync(recursive: true);
  final fixtures = buildFixtures();
  for (final MapEntry(:key, :value) in fixtures.entries) {
    File('${dir.path}/$key').writeAsBytesSync(value, flush: true);
  }
  stdout.writeln('Generated ${fixtures.length} fixture(s) in ${dir.path}.');
}

// ---------------------------------------------------------------------------
// Fixture contents (mock data only).

final List<_Cell?> _header = [
  _t('Date'),
  _t('Employee'),
  _t('Status'),
  _t('Amount'),
];

/// Blueprint "Testing and acceptance" reference dataset, row for row.
final List<List<_Cell?>> _basicRows = [
  _header,
  for (final (date, name, status, amount) in const [
    ('2026-12-02', 'nigar. aliyeva', 'Approved', '1520.5'),
    ('2026-12-02', 'nigar. aliyeva', 'Approved', '1900'),
    ('2026-12-02', 'elchin. huseynov', 'Approved', '1200'),
    ('2026-12-02', 'elchin. huseynov', 'Approved', '900'),
    ('2026-12-02', 'gunel. gasimova', 'Approved', '2100'),
    ('2026-12-02', 'ilkin. rzayev', 'Approved', '950'),
    ('2026-12-02', 'ramin. ahmadov', 'Cancelled', '400'),
    ('2026-12-02', 'aysel. mammadova', 'Approved', '300'),
    ('2026-12-01', 'tural. guliyev', 'Approved', '500'),
  ])
    [_t(date), _t(name), _t(status), _n(amount)],
];

_Book _edgeCasesBook() {
  // (date, name, amount cell, amount in minor units for the total row)
  final details = <(String, String, _Cell, int)>[
    ('2026-12-02', 'nigar. aliyeva', _n('1250.5'), 125050),
    ('2026-12-02', 'elchin. huseynov', _n('-150'), -15000), // negative
    ('', '', _n('0'), 0), // marker: blank row (skipped below)
    ('2026-12-02', 'gunel. gasimova', _n('150000'), 15000000), // > ceiling
    ('2026-12-02', 'ilkin. rzayev', _n('950'), 95000),
    ('2026-12-02', 'ilkin. rzayev', _n('950'), 95000), // duplicate
    ('2026-12-03', 'tural. guliyev', _n('500'), 50000), // second date
    ('2026-12-01', 'aysel. mammadova', _n('300'), 30000), // third date
    ('2026-12-02', 'ramin. ahmadov', _n('0'), 0), // zero
    ('', '', _n('0'), 0), // blank row
    ('2026-12-02', 'leyla. isgenderova', _t('1,250.50'), 125050),
    ('2026-12-02', 'orkhan. hasanov', _t('950.00 ₼'), 95000),
    ('2026-12-02', 'shafa. nabiyeva', _n('700', style: _currencyStyle), 70000),
    ('2026-12-02', 'ulvi. jafarov', _t('1 250,50'), 125050),
  ];
  final total = details.fold<int>(0, (sum, d) => sum + d.$4);
  return _Book([
    _Sheet('Sheet1', [
      [const _Inline('Satış hesabatı (sınaq məlumatı)')],
      [],
      _header,
      for (final (date, name, amount, _) in details)
        if (date.isEmpty) [] else [_t(date), _t(name), _t('Approved'), amount],
      [],
      [null, const _Inline('Cəmi'), null, _n(_decimal(total))],
    ]),
  ]);
}

_Book _hiddenAndFilterBook() => _Book([
  _Sheet(
    'Sheet1',
    [
      [..._header, _t('Note')],
      [_t('2026-12-02'), _t('nigar. aliyeva'), _t('Approved'), _n('1520.5')],
      [_t('2026-12-02'), _t('elchin. huseynov'), _t('Approved'), _n('1200')],
      [_t('2026-12-02'), _t('gunel. gasimova'), _t('Approved'), _n('2100')],
      // Row 5 is hidden.
      [_t('2026-12-02'), _t('ilkin. rzayev'), _t('Approved'), _n('950')],
      [
        _t('2026-12-02'),
        _t('aysel. mammadova'),
        _t('Approved'),
        _n('300'),
        _t('gizli qeyd'),
      ],
      // B7:B8 merged: the name sits in B7 only.
      [_t('2026-12-02'), _t('tural. guliyev'), _t('Approved'), _n('500')],
      [_t('2026-12-02'), null, _t('Approved'), _n('250')],
    ],
    hiddenRows: const {5},
    hiddenColumns: const {5},
    autoFilter: 'A1:E8',
    merges: const ['B7:B8'],
  ),
  _Sheet('Arxiv', [
    _header,
    [_t('2026-12-02'), _t('ramin. ahmadov'), _t('Approved'), _n('400')],
  ], state: 'hidden'),
  _Sheet('Sistem', [
    [_t('x')],
  ], state: 'veryHidden'),
]);

_Book _employeesImportBook() {
  const roster = [
    'nigar. aliyeva',
    'elchin. huseynov',
    'gunel. gasimova',
    'ilkin. rzayev',
    'aysel. mammadova',
    'tural. guliyev',
    'chinare. babayeva',
    'ramin. ahmadov',
    'shafa. nabiyeva',
    'ulvi. jafarov',
    'leyla. isgenderova',
    'orkhan. hasanov',
  ];
  return _Book([
    _Sheet('Sheet1', [
      [_t('Ad Soyad'), _t('İşçi kodu')],
      for (var i = 0; i < roster.length; i++)
        [_t(roster[i]), _t('M-${(i + 1).toString().padLeft(3, '0')}')],
      [],
      [_t('NİGAR ƏLİYEVA'), null], // same name key as row 2
      [_t('  Elçin   Hüseynov '), null], // extra spaces
      [_t('Ramin\u00A0Əhmədov\u200B'), null], // NBSP + zero-width space
      [_t('=HYPERLINK("x")'), null], // formula prefix
      [_t('@Test İşçi'), null], // formula prefix
      [null, _t('M-099')], // code without a name
      [_t('Test İşçi Yeni'), _t('M-001')], // code already used
      [_t('Test İşçi ${'Uzun' * 80}'), null], // overlong name
      [_t('Test İşçi Kod'), _t('+M-100')], // formula prefix in code
    ]),
  ]);
}

// ---------------------------------------------------------------------------
// Cells, sheets and books.

const int _dateStyle = 1;
const int _dateTimeStyle = 2;
const int _currencyStyle = 4;

sealed class _Cell {
  const _Cell();
}

/// Shared-string text cell.
final class _Text extends _Cell {
  const _Text(this.text);
  final String text;
}

/// Inline-string text cell (`t="inlineStr"`), the other string form.
final class _Inline extends _Cell {
  const _Inline(this.text);
  final String text;
}

/// Numeric cell written exactly as [value] (Excel's shortest decimal text).
final class _Number extends _Cell {
  const _Number(this.value, this.style);
  final String value;
  final int style;
}

/// Formula cell with no cached value.
final class _Formula extends _Cell {
  const _Formula(this.formula);
  final String formula;
}

_Cell _t(String text) => _Text(text);
_Cell _n(String value, {int style = 3}) => _Number(value, style);

final class _Sheet {
  const _Sheet(
    this.name,
    this.rows, {
    this.state,
    this.hiddenRows = const {},
    this.hiddenColumns = const {},
    this.autoFilter,
    this.merges = const [],
  });

  final String name;

  /// Row `i` is spreadsheet row `i + 1`; an empty list is a blank row.
  final List<List<_Cell?>> rows;
  final String? state;
  final Set<int> hiddenRows;
  final Set<int> hiddenColumns;
  final String? autoFilter;
  final List<String> merges;
}

final class _Book {
  const _Book(this.sheets, {this.macro = false, this.externalLink = false});

  final List<_Sheet> sheets;
  final bool macro;
  final bool externalLink;
}

String _decimal(int minor) {
  final sign = minor < 0 ? '-' : '';
  final abs = minor.abs();
  final cents = abs % 100;
  final whole = '$sign${abs ~/ 100}';
  if (cents == 0) return whole;
  return cents % 10 == 0
      ? '$whole.${cents ~/ 10}'
      : '$whole.${cents.toString().padLeft(2, '0')}';
}

String _column(int index) {
  var n = index + 1;
  var name = '';
  while (n > 0) {
    final rem = (n - 1) % 26;
    name = String.fromCharCode(65 + rem) + name;
    n = (n - 1) ~/ 26;
  }
  return name;
}

String _esc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

String _textElement(String s) {
  final preserve = s.trim() != s ? ' xml:space="preserve"' : '';
  return '<t$preserve>${_esc(s)}</t>';
}

// ---------------------------------------------------------------------------
// OOXML parts.

const String _xmlHead =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n';
const String _nsMain =
    'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
const String _nsRel =
    'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
const String _nsPkgRel =
    'http://schemas.openxmlformats.org/package/2006/relationships';

List<int> _xlsx(_Book book) {
  final shared = <String>[];
  final sharedIndex = <String, int>{};
  int share(String s) => sharedIndex.putIfAbsent(s, () {
    shared.add(s);
    return shared.length - 1;
  });

  final sheetXml = [for (final s in book.sheets) _sheetXml(s, share)];
  final n = book.sheets.length;
  final ct = StringBuffer(_xmlHead)
    ..write(
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>',
    );
  if (book.macro) {
    ct.write(
      '<Default Extension="bin" ContentType="application/vnd.ms-office.vbaProject"/>',
    );
  }
  ct.write(
    '<Override PartName="/xl/workbook.xml" ContentType="'
    '${book.macro ? 'application/vnd.ms-excel.sheet.macroEnabled.main+xml' : 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml'}"/>',
  );
  for (var i = 1; i <= n; i++) {
    ct.write(
      '<Override PartName="/xl/worksheets/sheet$i.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>',
    );
  }
  ct.write(
    '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
    '<Override PartName="/xl/sharedStrings.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sharedStrings+xml"/>',
  );
  if (book.externalLink) {
    ct.write(
      '<Override PartName="/xl/externalLinks/externalLink1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.externalLink+xml"/>',
    );
  }
  ct.write('</Types>');

  final wb = StringBuffer(_xmlHead)
    ..write('<workbook xmlns="$_nsMain" xmlns:r="$_nsRel"><sheets>');
  for (var i = 0; i < n; i++) {
    final s = book.sheets[i];
    final state = s.state == null ? '' : ' state="${s.state}"';
    wb.write(
      '<sheet name="${_esc(s.name)}" sheetId="${i + 1}"$state r:id="rId${i + 1}"/>',
    );
  }
  wb.write('</sheets>');
  if (book.externalLink) {
    wb.write(
      '<externalReferences><externalReference r:id="rId${n + 3}"/></externalReferences>',
    );
  }
  final filters = [
    for (var i = 0; i < n; i++)
      if (book.sheets[i].autoFilter case final ref?)
        '<definedName name="_xlnm._FilterDatabase" localSheetId="$i" hidden="1">'
            "'${book.sheets[i].name}'!${_absolute(ref)}</definedName>",
  ];
  if (filters.isNotEmpty) {
    wb.write('<definedNames>${filters.join()}</definedNames>');
  }
  wb.write('</workbook>');

  final wbRels = StringBuffer(_xmlHead)
    ..write('<Relationships xmlns="$_nsPkgRel">');
  for (var i = 1; i <= n; i++) {
    wbRels.write(
      '<Relationship Id="rId$i" Type="$_nsRel/worksheet" Target="worksheets/sheet$i.xml"/>',
    );
  }
  wbRels.write(
    '<Relationship Id="rId${n + 1}" Type="$_nsRel/styles" Target="styles.xml"/>'
    '<Relationship Id="rId${n + 2}" Type="$_nsRel/sharedStrings" Target="sharedStrings.xml"/>',
  );
  if (book.externalLink) {
    wbRels.write(
      '<Relationship Id="rId${n + 3}" Type="$_nsRel/externalLink" Target="externalLinks/externalLink1.xml"/>',
    );
  }
  if (book.macro) {
    wbRels.write(
      '<Relationship Id="rId${n + 4}" Type="http://schemas.microsoft.com/office/2006/relationships/vbaProject" Target="vbaProject.bin"/>',
    );
  }
  wbRels.write('</Relationships>');

  final sst = StringBuffer(_xmlHead)
    ..write(
      '<sst xmlns="$_nsMain" count="${shared.length}" uniqueCount="${shared.length}">',
    );
  for (final s in shared) {
    sst.write('<si>${_textElement(s)}</si>');
  }
  sst.write('</sst>');

  return _zip([
    _ZipEntry('[Content_Types].xml', utf8.encode(ct.toString())),
    _ZipEntry(
      '_rels/.rels',
      utf8.encode(
        '$_xmlHead<Relationships xmlns="$_nsPkgRel">'
        '<Relationship Id="rId1" Type="$_nsRel/officeDocument" Target="xl/workbook.xml"/>'
        '</Relationships>',
      ),
    ),
    _ZipEntry('xl/workbook.xml', utf8.encode(wb.toString())),
    _ZipEntry('xl/_rels/workbook.xml.rels', utf8.encode(wbRels.toString())),
    for (var i = 0; i < n; i++)
      _ZipEntry('xl/worksheets/sheet${i + 1}.xml', utf8.encode(sheetXml[i])),
    _ZipEntry('xl/styles.xml', utf8.encode(_stylesXml)),
    _ZipEntry('xl/sharedStrings.xml', utf8.encode(sst.toString())),
    if (book.externalLink) ...[
      _ZipEntry(
        'xl/externalLinks/externalLink1.xml',
        utf8.encode(
          '$_xmlHead<externalLink xmlns="$_nsMain" xmlns:r="$_nsRel">'
          '<externalBook r:id="rId1"><sheetNames><sheetName val="Sheet1"/>'
          '</sheetNames></externalBook></externalLink>',
        ),
      ),
      _ZipEntry(
        'xl/externalLinks/_rels/externalLink1.xml.rels',
        utf8.encode(
          '$_xmlHead<Relationships xmlns="$_nsPkgRel">'
          '<Relationship Id="rId1" Type="$_nsRel/externalLinkPath" '
          'Target="file:///C:/Mock/other_book.xlsx" TargetMode="External"/>'
          '</Relationships>',
        ),
      ),
    ],
    if (book.macro)
      _ZipEntry(
        'xl/vbaProject.bin',
        ascii.encode('MOCK VBA PLACEHOLDER - NOT A REAL MACRO PROJECT'),
      ),
  ]);
}

String _absolute(String ref) => ref
    .split(':')
    .map(
      (p) => p.replaceAllMapped(RegExp(r'^([A-Z]+)(\d+)$'), (m) {
        return '\$${m[1]}\$${m[2]}';
      }),
    )
    .join(':');

String _sheetXml(_Sheet sheet, int Function(String) share) {
  final b = StringBuffer(_xmlHead)
    ..write('<worksheet xmlns="$_nsMain" xmlns:r="$_nsRel">');
  if (sheet.hiddenColumns.isNotEmpty) {
    b.write('<cols>');
    for (final c in sheet.hiddenColumns.toList()..sort()) {
      b.write('<col min="$c" max="$c" width="9" hidden="1" customWidth="1"/>');
    }
    b.write('</cols>');
  }
  b.write('<sheetData>');
  for (var r = 0; r < sheet.rows.length; r++) {
    final rowNo = r + 1;
    final cells = sheet.rows[r];
    final hidden = sheet.hiddenRows.contains(rowNo);
    if (cells.every((c) => c == null) && !hidden) continue;
    b.write('<row r="$rowNo"${hidden ? ' hidden="1"' : ''}>');
    for (var c = 0; c < cells.length; c++) {
      final ref = '${_column(c)}$rowNo';
      switch (cells[c]) {
        case null:
          break;
        case _Text(:final text):
          b.write('<c r="$ref" t="s"><v>${share(text)}</v></c>');
        case _Inline(:final text):
          b.write(
            '<c r="$ref" t="inlineStr"><is>${_textElement(text)}</is></c>',
          );
        case _Number(:final value, :final style):
          b.write('<c r="$ref" s="$style"><v>$value</v></c>');
        case _Formula(:final formula):
          b.write('<c r="$ref"><f>${_esc(formula)}</f></c>');
      }
    }
    b.write('</row>');
  }
  b.write('</sheetData>');
  if (sheet.autoFilter case final ref?) {
    b.write('<autoFilter ref="$ref"/>');
  }
  if (sheet.merges.isNotEmpty) {
    b.write('<mergeCells count="${sheet.merges.length}">');
    for (final m in sheet.merges) {
      b.write('<mergeCell ref="$m"/>');
    }
    b.write('</mergeCells>');
  }
  b.write('</worksheet>');
  return b.toString();
}

/// Styles: 0 general, 1 date (14), 2 date-time (22), 3 `#,##0.00` (4),
/// 4 custom currency `#,##0.00 "₼"` (164).
const String _stylesXml =
    '$_xmlHead<styleSheet xmlns="$_nsMain">'
    '<numFmts count="1"><numFmt numFmtId="164" formatCode="#,##0.00\\ &quot;₼&quot;"/></numFmts>'
    '<fonts count="1"><font><sz val="11"/><name val="Calibri"/></font></fonts>'
    '<fills count="2"><fill><patternFill patternType="none"/></fill>'
    '<fill><patternFill patternType="gray125"/></fill></fills>'
    '<borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>'
    '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
    '<cellXfs count="5">'
    '<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
    '<xf numFmtId="14" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>'
    '<xf numFmtId="22" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>'
    '<xf numFmtId="4" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>'
    '<xf numFmtId="164" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>'
    '</cellXfs>'
    '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>'
    '</styleSheet>';

// ---------------------------------------------------------------------------
// Non-zip hostile files.

/// Header-shaped OLE compound file bytes (the container used by `.xls` and
/// by password-protected Office files) with fake directory entries named
/// [streams]. Not a real workbook or encrypted package: just enough for a
/// gate to recognize and refuse it.
List<int> _oleCompoundFile(List<String> streams) {
  final bytes = List<int>.filled(1536, 0);
  const magic = [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1];
  bytes.setRange(0, 8, magic);
  bytes
    ..[0x18] =
        0x3E // minor version
    ..[0x1A] =
        0x03 // major version 3
    ..[0x1C] =
        0xFE // byte order mark
    ..[0x1D] = 0xFF
    ..[0x1E] = 0x09; // sector shift: 512-byte sectors
  // Directory entries at sector 0 (file offset 512), 128 bytes each:
  // UTF-16LE name, then the name length in bytes including the terminator.
  for (var i = 0; i < streams.length; i++) {
    final offset = 512 + 128 * i;
    final units = streams[i].codeUnits;
    for (var j = 0; j < units.length; j++) {
      bytes[offset + 2 * j] = units[j] & 0xFF;
      bytes[offset + 2 * j + 1] = units[j] >> 8;
    }
    bytes[offset + 64] = (units.length + 1) * 2;
    bytes[offset + 66] = 2; // object type: stream
  }
  return bytes;
}

// ---------------------------------------------------------------------------
// ZIP writer.

final class _ZipEntry {
  _ZipEntry(this.name, this.data)
    : method = 0,
      crc = _crc32(data),
      uncompressedSize = data.length;

  _ZipEntry.deflated(
    this.name,
    this.data, {
    required this.crc,
    required this.uncompressedSize,
  }) : method = 8;

  final String name;

  /// Stored bytes (compressed when [method] is 8).
  final List<int> data;
  final int method;
  final int crc;
  final int uncompressedSize;
}

/// DOS date for 1980-01-01 (the fixed timestamp of every entry), time 00:00.
const int _dosDate = (0 << 9) | (1 << 5) | 1;

List<int> _zip(List<_ZipEntry> entries) {
  final out = BytesBuilder(copy: false);
  final central = BytesBuilder(copy: false);
  for (final e in entries) {
    final name = utf8.encode(e.name);
    final offset = out.length;
    out
      ..add(_le32(0x04034b50))
      ..add(_le16(20)) // version needed
      ..add(_le16(0)) // flags
      ..add(_le16(e.method))
      ..add(_le16(0)) // time
      ..add(_le16(_dosDate))
      ..add(_le32(e.crc))
      ..add(_le32(e.data.length))
      ..add(_le32(e.uncompressedSize))
      ..add(_le16(name.length))
      ..add(_le16(0)) // extra length
      ..add(name)
      ..add(e.data);
    central
      ..add(_le32(0x02014b50))
      ..add(_le16(20)) // version made by
      ..add(_le16(20)) // version needed
      ..add(_le16(0))
      ..add(_le16(e.method))
      ..add(_le16(0))
      ..add(_le16(_dosDate))
      ..add(_le32(e.crc))
      ..add(_le32(e.data.length))
      ..add(_le32(e.uncompressedSize))
      ..add(_le16(name.length))
      ..add(_le16(0)) // extra
      ..add(_le16(0)) // comment
      ..add(_le16(0)) // disk
      ..add(_le16(0)) // internal attributes
      ..add(_le32(0)) // external attributes
      ..add(_le32(offset))
      ..add(name);
  }
  final centralOffset = out.length;
  final centralBytes = central.takeBytes();
  out
    ..add(centralBytes)
    ..add(_le32(0x06054b50))
    ..add(_le16(0))
    ..add(_le16(0))
    ..add(_le16(entries.length))
    ..add(_le16(entries.length))
    ..add(_le32(centralBytes.length))
    ..add(_le32(centralOffset))
    ..add(_le16(0)); // comment length
  return out.takeBytes();
}

List<int> _le16(int v) => [v & 0xFF, (v >> 8) & 0xFF];
List<int> _le32(int v) => [
  v & 0xFF,
  (v >> 8) & 0xFF,
  (v >> 16) & 0xFF,
  (v >> 24) & 0xFF,
];

final List<int> _crcTable = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
  }
  return c;
});

int _crc32(List<int> data, [int crc = 0]) {
  var c = crc ^ 0xFFFFFFFF;
  for (final b in data) {
    c = _crcTable[(c ^ b) & 0xFF] ^ (c >> 8);
  }
  return c ^ 0xFFFFFFFF;
}

// ---------------------------------------------------------------------------
// Zip bomb.

/// A small valid workbook plus `customXml/padding.xml`: 200 MiB of spaces
/// deflated to about 200 KB (ratio about 1000:1). The declared sizes are
/// honest, so a gate must reject it by size or ratio before inflating.
List<int> _zipBomb() {
  final workbook = _xlsx(_Book([_Sheet('Sheet1', _basicRows)]));
  final base = _storedEntries(workbook);
  final chunk = List<int>.filled(1 << 20, 0x20);
  var crc = 0;
  for (var i = 0; i < zipBombUncompressedBytes >> 20; i++) {
    crc = _crc32(chunk, crc);
  }
  return _zip([
    ...base,
    _ZipEntry.deflated(
      'customXml/padding.xml',
      _deflateRepeatedByte(0x20, zipBombUncompressedBytes),
      crc: crc,
      uncompressedSize: zipBombUncompressedBytes,
    ),
  ]);
}

/// Re-reads the stored entries of a zip this file wrote.
List<_ZipEntry> _storedEntries(List<int> zip) {
  final entries = <_ZipEntry>[];
  var o = 0;
  int u16(int at) => zip[at] | (zip[at + 1] << 8);
  int u32(int at) => u16(at) | (u16(at + 2) << 16);
  while (u32(o) == 0x04034b50) {
    final size = u32(o + 18);
    final nameLen = u16(o + 26);
    final name = utf8.decode(zip.sublist(o + 30, o + 30 + nameLen));
    final start = o + 30 + nameLen + u16(o + 28);
    entries.add(_ZipEntry(name, zip.sublist(start, start + size)));
    o = start + size;
  }
  return entries;
}

/// Raw deflate stream (one dynamic-Huffman block) for [count] copies of
/// [byte]: one literal, then back-references of length 258 at distance 1,
/// each coded in 2 bits. Hand-written so the output is identical on every
/// platform (no zlib).
List<int> _deflateRepeatedByte(int byte, int count) {
  final w = _BitWriter()
    ..bits(1, 1) // BFINAL
    ..bits(2, 2) // BTYPE = dynamic Huffman
    ..bits(286 - 257, 5) // HLIT
    ..bits(1 - 1, 5) // HDIST
    ..bits(18 - 4, 4); // HCLEN
  // Code-length alphabet: symbols 1, 2, 17, 18 all get 2-bit codes
  // (canonical: 1 = 00, 2 = 01, 17 = 10, 18 = 11).
  const order = [16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1];
  for (final sym in order) {
    w.bits(const {1: 2, 2: 2, 17: 2, 18: 2}[sym] ?? 0, 3);
  }
  void zeros(int run) => w
    ..huff(3, 2) // symbol 18: run of 11..138 zeros
    ..bits(run - 11, 7);
  // Literal/length lengths: byte -> 2, 256 (end) -> 2, 285 (length 258)
  // -> 1; distance code 0 -> 1. Canonical codes: 285 = 0, byte = 10,
  // 256 = 11, distance 0 = 0.
  assert(byte < 256 && byte >= 11, 'zero runs below assume byte >= 11');
  zeros(byte);
  w.huff(1, 2); // length 2 for [byte]
  var gap = 255 - byte;
  while (gap > 0) {
    final run = gap > 138 ? 138 : gap;
    zeros(run);
    gap -= run;
  }
  w.huff(1, 2); // 256: length 2
  zeros(28); // 257..284
  w
    ..huff(0, 2) // 285: length 1
    ..huff(0, 2); // distance 0: length 1

  w.huff(2, 2); // the first literal
  var remaining = count - 1;
  while (remaining >= 258) {
    w
      ..huff(0, 1) // length 258
      ..huff(0, 1); // distance 1
    remaining -= 258;
  }
  for (; remaining > 0; remaining--) {
    w.huff(2, 2);
  }
  w.huff(3, 2); // end of block
  return w.finish();
}

/// Deflate bit packing: fields least-significant bit first, Huffman codes
/// most-significant bit first.
final class _BitWriter {
  final BytesBuilder _out = BytesBuilder(copy: false);
  final List<int> _buffer = [];
  int _acc = 0;
  int _count = 0;

  void bits(int value, int length) {
    for (var i = 0; i < length; i++) {
      _push((value >> i) & 1);
    }
  }

  void huff(int code, int length) {
    for (var i = length - 1; i >= 0; i--) {
      _push((code >> i) & 1);
    }
  }

  void _push(int bit) {
    _acc |= bit << _count;
    if (++_count == 8) {
      _buffer.add(_acc);
      _acc = 0;
      _count = 0;
      if (_buffer.length == 4096) {
        _out.add(List<int>.of(_buffer));
        _buffer.clear();
      }
    }
  }

  List<int> finish() {
    if (_count > 0) _buffer.add(_acc);
    _out.add(_buffer);
    return _out.takeBytes();
  }
}
