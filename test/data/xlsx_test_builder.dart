import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Builds small synthetic `.xlsx` files for reader tests (stored zip, real
/// CRC-32). Files are written to a temp folder only, never committed.
const String nsMain =
    'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
const String _nsRel =
    'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
const String _nsPkg =
    'http://schemas.openxmlformats.org/package/2006/relationships';

/// One worksheet: its name, optional `state` and full worksheet XML.
typedef TestSheet = ({String name, String? state, String xml});

/// Wraps [inner] (`<sheetData>…</sheetData>` and friends) in a worksheet.
String worksheet(String inner) =>
    '<?xml version="1.0" encoding="UTF-8"?>'
    '<worksheet xmlns="$nsMain" xmlns:r="$_nsRel">$inner</worksheet>';

/// Inline-string cell.
String inl(String ref, String text) =>
    '<c r="$ref" t="inlineStr"><is><t>$text</t></is></c>';

/// Numeric cell.
String nc(String ref, String value) => '<c r="$ref"><v>$value</v></c>';

/// The standard `Date | Employee | Status | Amount` header in row 1.
String header({int row = 1}) =>
    '<row r="$row">${inl('A$row', 'Date')}${inl('B$row', 'Employee')}'
    '${inl('C$row', 'Status')}${inl('D$row', 'Amount')}</row>';

/// A standard data row.
String dataRow(int r, String date, String name, String status, String amount) =>
    '<row r="$r">${inl('A$r', date)}${inl('B$r', name)}${inl('C$r', status)}'
    '${nc('D$r', amount)}</row>';

/// Writes a workbook with [sheets] to [path].
void writeTestXlsx(
  String path,
  List<TestSheet> sheets, {
  String? sharedStringsXml,
  String workbookPr = '',
}) {
  final ct = StringBuffer(
    '<?xml version="1.0" encoding="UTF-8"?>'
    '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
    '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
    '<Default Extension="xml" ContentType="application/xml"/>'
    '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>',
  );
  final wb = StringBuffer(
    '<?xml version="1.0" encoding="UTF-8"?>'
    '<workbook xmlns="$nsMain" xmlns:r="$_nsRel">$workbookPr<sheets>',
  );
  final rels = StringBuffer(
    '<?xml version="1.0" encoding="UTF-8"?><Relationships xmlns="$_nsPkg">',
  );
  final entries = <String, String>{};
  for (var i = 0; i < sheets.length; i++) {
    final s = sheets[i];
    final state = s.state == null ? '' : ' state="${s.state}"';
    wb.write(
      '<sheet name="${s.name}" sheetId="${i + 1}"$state r:id="rId${i + 1}"/>',
    );
    rels.write(
      '<Relationship Id="rId${i + 1}" Type="$_nsRel/worksheet" '
      'Target="worksheets/sheet${i + 1}.xml"/>',
    );
    entries['xl/worksheets/sheet${i + 1}.xml'] = s.xml;
  }
  if (sharedStringsXml != null) {
    rels.write(
      '<Relationship Id="rId99" Type="$_nsRel/sharedStrings" '
      'Target="sharedStrings.xml"/>',
    );
    entries['xl/sharedStrings.xml'] = sharedStringsXml;
  }
  wb.write('</sheets></workbook>');
  rels.write('</Relationships>');
  ct.write('</Types>');
  final all = <String, String>{
    '[Content_Types].xml': ct.toString(),
    '_rels/.rels':
        '<?xml version="1.0" encoding="UTF-8"?><Relationships xmlns="$_nsPkg">'
        '<Relationship Id="rId1" Type="$_nsRel/officeDocument" '
        'Target="xl/workbook.xml"/></Relationships>',
    'xl/workbook.xml': wb.toString(),
    'xl/_rels/workbook.xml.rels': rels.toString(),
    ...entries,
  };
  File(path).writeAsBytesSync(_storedZip(all));
}

List<int> _storedZip(Map<String, String> files) {
  final out = BytesBuilder();
  final central = BytesBuilder();
  void u16(BytesBuilder b, int v) => b.add([v & 0xFF, (v >> 8) & 0xFF]);
  void u32(BytesBuilder b, int v) {
    u16(b, v & 0xFFFF);
    u16(b, (v >> 16) & 0xFFFF);
  }

  for (final MapEntry(:key, :value) in files.entries) {
    final name = utf8.encode(key);
    final data = utf8.encode(value);
    final crc = _crc32(data);
    final offset = out.length;
    u32(out, 0x04034b50);
    for (final v in [20, 0x0800, 0, 0, 0x21]) {
      u16(out, v);
    }
    u32(out, crc);
    u32(out, data.length);
    u32(out, data.length);
    u16(out, name.length);
    u16(out, 0);
    out
      ..add(name)
      ..add(data);
    u32(central, 0x02014b50);
    for (final v in [20, 20, 0x0800, 0, 0, 0x21]) {
      u16(central, v);
    }
    u32(central, crc);
    u32(central, data.length);
    u32(central, data.length);
    for (final v in [name.length, 0, 0, 0, 0]) {
      u16(central, v);
    }
    u32(central, 0);
    u32(central, offset);
    central.add(name);
  }
  final cdOffset = out.length;
  final cd = central.takeBytes();
  out.add(cd);
  u32(out, 0x06054b50);
  for (final v in [0, 0, files.length, files.length]) {
    u16(out, v);
  }
  u32(out, cd.length);
  u32(out, cdOffset);
  u16(out, 0);
  return out.takeBytes();
}

int _crc32(List<int> data) {
  var c = 0xFFFFFFFF;
  for (final byte in data) {
    c ^= byte;
    for (var k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
    }
  }
  return c ^ 0xFFFFFFFF;
}
