import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'excel_gate_failure.dart';

/// Limits of the intake gate (D-033). Sendable to a worker isolate.
final class ExcelGateConfig {
  /// Creates an [ExcelGateConfig]; the defaults are the D-033 limits.
  const ExcelGateConfig({
    this.maxFileBytes = 10 * 1024 * 1024,
    this.maxUncompressedBytes = 50 * 1024 * 1024,
    this.maxCompressionRatio = 100,
    this.maxZipEntries = 2000,
    this.timeout = const Duration(seconds: 15),
  });

  /// Largest accepted file on disk.
  final int maxFileBytes;

  /// Largest accepted sum of uncompressed entry sizes.
  final int maxUncompressedBytes;

  /// Largest accepted uncompressed:compressed ratio, per entry and overall.
  final int maxCompressionRatio;

  /// Largest accepted number of zip entries.
  final int maxZipEntries;

  /// Time the worker gets before it is killed.
  final Duration timeout;
}

/// Outcome of [inspectXlsxContainer]: a failure code, or the entry count.
final class XlsxInspection {
  /// The container passed every check.
  const XlsxInspection.ok(this.entryCount) : code = null, detailCode = null;

  /// The container was refused.
  const XlsxInspection.failed(ExcelGateFailureCode this.code, this.detailCode)
    : entryCount = 0;

  /// Failure category, or `null` when the container passed.
  final ExcelGateFailureCode? code;

  /// Machine-readable sub-code (never file content).
  final String? detailCode;

  /// Number of zip entries (0 on failure).
  final int entryCount;
}

/// Inspects the staged copy at a path; runs inside a worker isolate.
typedef XlsxInspector =
    XlsxInspection Function(String path, ExcelGateConfig config);

/// Checks that the file at [path] is a plain, safe `.xlsx` container, without
/// trusting any size it declares:
/// - size `1..maxFileBytes`, zip magic (an OLE header means legacy `.xls` or
///   a password-protected workbook);
/// - a well-formed end record and central directory (no zip64, no
///   multi-disk), at most `maxZipEntries` entries, safe and unique entry
///   names, no encrypted entries, stored or deflated only;
/// - declared sizes within `maxUncompressedBytes` and `maxCompressionRatio`;
/// - no `vbaProject.bin`, no `xl/externalLinks/`, `[Content_Types].xml` and
///   `xl/workbook.xml` present;
/// - every entry inflated with a hard cap at its declared size, its real
///   size and CRC-32 compared, so a lying header is caught before more than
///   that size is produced;
/// - no macro content type, external reference or external-link relation.
XlsxInspection inspectXlsxContainer(String path, ExcelGateConfig config) {
  final parts = readVerifiedXlsxParts(path, config, (_) => false);
  final code = parts.code;
  return code == null
      ? XlsxInspection.ok(parts.entryCount)
      : XlsxInspection.failed(code, parts.detailCode);
}

/// Verified parts of a container: the bytes of every kept entry, or the
/// failure of [inspectXlsxContainer].
final class XlsxParts {
  const XlsxParts._ok(this.entryCount, this.parts)
    : code = null,
      detailCode = null;

  const XlsxParts._failed(ExcelGateFailureCode this.code, this.detailCode)
    : entryCount = 0,
      parts = const <String, Uint8List>{};

  /// Failure category, or `null` when the container passed.
  final ExcelGateFailureCode? code;

  /// Machine-readable sub-code (never file content).
  final String? detailCode;

  /// Number of zip entries (0 on failure).
  final int entryCount;

  /// Inflated, size- and CRC-checked bytes by lowercase entry name.
  final Map<String, Uint8List> parts;
}

/// Runs every [inspectXlsxContainer] check and also returns the verified
/// bytes of each entry whose lowercase name satisfies [keep]. The sales
/// reader calls this on the staged copy again, so the bytes it parses are
/// exactly the bytes that passed the checks.
XlsxParts readVerifiedXlsxParts(
  String path,
  ExcelGateConfig config,
  bool Function(String lowerName) keep,
) {
  final Uint8List bytes;
  try {
    final file = File(path);
    final length = file.lengthSync();
    if (length == 0) {
      return const XlsxParts._failed(
        ExcelGateFailureCode.fileEmpty,
        'zero_bytes',
      );
    }
    if (length > config.maxFileBytes) {
      return const XlsxParts._failed(
        ExcelGateFailureCode.fileTooLarge,
        'max_file_bytes',
      );
    }
    bytes = file.readAsBytesSync();
  } on FileSystemException {
    return const XlsxParts._failed(
      ExcelGateFailureCode.inspectionFailed,
      'read',
    );
  }
  if (bytes.isEmpty) {
    return const XlsxParts._failed(
      ExcelGateFailureCode.fileEmpty,
      'zero_bytes',
    );
  }
  if (bytes.length > config.maxFileBytes) {
    return const XlsxParts._failed(
      ExcelGateFailureCode.fileTooLarge,
      'max_file_bytes',
    );
  }
  try {
    final inspector = _ZipInspector(bytes, config, keep);
    final kept = inspector.run();
    return XlsxParts._ok(inspector.entryCount, kept);
  } on _Refused catch (r) {
    return XlsxParts._failed(r.code, r.detail);
  }
}

/// Internal control flow: the first failed check ends the inspection.
final class _Refused implements Exception {
  const _Refused(this.code, this.detail);
  final ExcelGateFailureCode code;
  final String detail;
}

Never _corrupt(String detail) =>
    throw _Refused(ExcelGateFailureCode.corruptOrInvalidXlsx, detail);

Never _bomb(String detail) =>
    throw _Refused(ExcelGateFailureCode.zipBombOrOversized, detail);

final class _Entry {
  _Entry({
    required this.name,
    required this.nameBytes,
    required this.flags,
    required this.method,
    required this.crc,
    required this.compressedSize,
    required this.uncompressedSize,
    required this.localOffset,
  });

  final String name;
  final Uint8List nameBytes;
  final int flags;
  final int method;
  final int crc;
  final int compressedSize;
  final int uncompressedSize;
  final int localOffset;
}

final class _ZipInspector {
  _ZipInspector(this._b, this._config, this._keep);

  final Uint8List _b;
  final ExcelGateConfig _config;
  final bool Function(String lowerName) _keep;
  int entryCount = 0;

  static const _contentTypes = '[content_types].xml';
  static const _workbook = 'xl/workbook.xml';
  static const _workbookRels = 'xl/_rels/workbook.xml.rels';

  int _u16(int at) {
    if (at < 0 || at + 2 > _b.length) _corrupt('out_of_bounds');
    return _b[at] | (_b[at + 1] << 8);
  }

  int _u32(int at) => _u16(at) | (_u16(at + 2) << 16);

  Map<String, Uint8List> run() {
    if (_b.length >= 4 &&
        _b[0] == 0xD0 &&
        _b[1] == 0xCF &&
        _b[2] == 0x11 &&
        _b[3] == 0xE0) {
      throw const _Refused(
        ExcelGateFailureCode.passwordProtectedOrLegacy,
        'ole_compound_file',
      );
    }
    if (_b.length < 4 || _u32(0) != 0x04034b50) _corrupt('not_zip');

    final entries = _centralDirectory();
    entryCount = entries.length;
    final byName = {for (final e in entries) e.name.toLowerCase(): e};
    if (!byName.containsKey(_contentTypes) || !byName.containsKey(_workbook)) {
      _corrupt('missing_part');
    }

    final kept = <String, Uint8List>{};
    for (final e in entries) {
      final lower = e.name.toLowerCase();
      final keep =
          lower == _contentTypes ||
          lower == _workbook ||
          lower == _workbookRels ||
          _keep(lower);
      final data = _inflateVerified(e, keep: keep);
      if (keep) kept[lower] = data!;
    }

    String text(String part) => utf8
        .decode(kept[part] ?? Uint8List(0), allowMalformed: true)
        .toLowerCase();
    final contentTypes = text(_contentTypes);
    if (contentTypes.contains('macroenabled') ||
        contentTypes.contains('vbaproject')) {
      throw const _Refused(
        ExcelGateFailureCode.macroNotAllowed,
        'macro_content_type',
      );
    }
    if (text(_workbook).contains('<externalreferences')) {
      throw const _Refused(
        ExcelGateFailureCode.externalLinksNotAllowed,
        'external_references',
      );
    }
    if (text(_workbookRels).contains('/externallink"')) {
      throw const _Refused(
        ExcelGateFailureCode.externalLinksNotAllowed,
        'external_link_relationship',
      );
    }
    return kept;
  }

  List<_Entry> _centralDirectory() {
    // End record: the last 22 bytes plus at most a 65,535-byte comment, and
    // the comment must reach exactly to the end of the file.
    var eocd = -1;
    final lowest = _b.length - 22 - 0xFFFF;
    for (var i = _b.length - 22; i >= 0 && i >= lowest; i--) {
      if (_u32(i) == 0x06054b50 && i + 22 + _u16(i + 20) == _b.length) {
        eocd = i;
        break;
      }
    }
    if (eocd < 0) _corrupt('no_end_record');
    if (_u16(eocd + 4) != 0 || _u16(eocd + 6) != 0) _corrupt('multi_disk');
    final count = _u16(eocd + 10);
    final cdSize = _u32(eocd + 12);
    final cdOffset = _u32(eocd + 16);
    if (count != _u16(eocd + 8)) _corrupt('multi_disk');
    if (count == 0xFFFF || cdSize == 0xFFFFFFFF || cdOffset == 0xFFFFFFFF) {
      _corrupt('zip64_unsupported');
    }
    if (count > _config.maxZipEntries) _bomb('entry_count');
    if (cdOffset + cdSize > eocd) _corrupt('central_directory_bounds');

    final entries = <_Entry>[];
    final seen = <String>{};
    var totalUncompressed = 0;
    var totalCompressed = 0;
    var o = cdOffset;
    final cdEnd = cdOffset + cdSize;
    for (var i = 0; i < count; i++) {
      if (o + 46 > cdEnd || _u32(o) != 0x02014b50) {
        _corrupt('central_directory_entry');
      }
      final flags = _u16(o + 8);
      final method = _u16(o + 10);
      final compressed = _u32(o + 20);
      final uncompressed = _u32(o + 24);
      final nameLen = _u16(o + 28);
      final next = o + 46 + nameLen + _u16(o + 30) + _u16(o + 32);
      if (next > cdEnd) _corrupt('central_directory_entry');
      final nameBytes = Uint8List.sublistView(_b, o + 46, o + 46 + nameLen);
      final String name;
      try {
        name = utf8.decode(nameBytes);
      } on FormatException {
        _corrupt('entry_name_encoding');
      }
      if (!_isSafeName(name)) _corrupt('unsafe_entry_name');
      if (!seen.add(name.toLowerCase())) _corrupt('duplicate_entry');
      if (flags & 1 != 0) {
        throw const _Refused(
          ExcelGateFailureCode.passwordProtectedOrLegacy,
          'zip_encrypted_entry',
        );
      }
      if (method != 0 && method != 8) _corrupt('unsupported_method');
      if (method == 0 && compressed != uncompressed) {
        _corrupt('stored_size_mismatch');
      }

      final lower = name.toLowerCase();
      if (lower == 'vbaproject.bin' || lower.endsWith('/vbaproject.bin')) {
        throw const _Refused(
          ExcelGateFailureCode.macroNotAllowed,
          'vba_project',
        );
      }
      if (lower.startsWith('xl/externallinks/')) {
        throw const _Refused(
          ExcelGateFailureCode.externalLinksNotAllowed,
          'external_link_part',
        );
      }

      totalUncompressed += uncompressed;
      totalCompressed += compressed;
      if (totalUncompressed > _config.maxUncompressedBytes) {
        _bomb('uncompressed_total');
      }
      if (uncompressed > _config.maxCompressionRatio * _max1(compressed)) {
        _bomb('compression_ratio');
      }
      entries.add(
        _Entry(
          name: name,
          nameBytes: nameBytes,
          flags: flags,
          method: method,
          crc: _u32(o + 16),
          compressedSize: compressed,
          uncompressedSize: uncompressed,
          localOffset: _u32(o + 42),
        ),
      );
      o = next;
    }
    if (totalUncompressed >
        _config.maxCompressionRatio * _max1(totalCompressed)) {
      _bomb('compression_ratio');
    }
    return entries;
  }

  static int _max1(int v) => v < 1 ? 1 : v;

  static bool _isSafeName(String name) {
    if (name.isEmpty ||
        name.startsWith('/') ||
        name.contains(r'\') ||
        name.contains(':') ||
        name.contains('\u0000')) {
      return false;
    }
    return !name.split('/').any((s) => s == '..' || s == '.');
  }

  /// Inflates [e] with a hard cap at its declared size and checks its real
  /// size and CRC-32. Returns the bytes only when [keep] is true.
  Uint8List? _inflateVerified(_Entry e, {required bool keep}) {
    final lo = e.localOffset;
    if (_u32(lo) != 0x04034b50) _corrupt('local_header');
    final localNameLen = _u16(lo + 26);
    final start = lo + 30 + localNameLen + _u16(lo + 28);
    if (localNameLen != e.nameBytes.length) _corrupt('local_header');
    for (var i = 0; i < localNameLen; i++) {
      if (_b[lo + 30 + i] != e.nameBytes[i]) _corrupt('local_header');
    }
    if ((_u16(lo + 6) & 1) != (e.flags & 1)) _corrupt('local_header');
    final end = start + e.compressedSize;
    if (end > _b.length) _corrupt('entry_data_bounds');
    final compressed = Uint8List.sublistView(_b, start, end);

    final sink = _VerifyingSink(e.uncompressedSize, keep: keep);
    if (e.method == 0) {
      sink.add(compressed);
    } else {
      try {
        final inflater = ZLibDecoder(raw: true).startChunkedConversion(sink);
        // Small input chunks bound how much one step can inflate.
        for (var at = 0; at < compressed.length && !sink.overflow; at += 1024) {
          final stop = at + 1024 < compressed.length
              ? at + 1024
              : compressed.length;
          inflater.add(Uint8List.sublistView(compressed, at, stop));
        }
        if (!sink.overflow) inflater.close();
      } on FormatException {
        _corrupt('inflate_error');
      } on FileSystemException {
        _corrupt('inflate_error'); // dart:io reports zlib errors this way
      }
    }
    if (sink.overflow) _bomb('size_mismatch');
    if (sink.count != e.uncompressedSize) _corrupt('size_short');
    if (sink.crc != e.crc) _corrupt('crc_mismatch');
    return keep ? sink.bytes() : null;
  }
}

/// Counts, checksums and optionally keeps inflated bytes; flags overflow as
/// soon as more than [limit] bytes arrive (and keeps nothing past it).
final class _VerifyingSink implements Sink<List<int>> {
  _VerifyingSink(this.limit, {required this.keep});

  final int limit;
  final bool keep;
  final BytesBuilder _kept = BytesBuilder(copy: false);
  int count = 0;
  bool overflow = false;
  int _crc = 0xFFFFFFFF;

  int get crc => _crc ^ 0xFFFFFFFF;

  @override
  void add(List<int> data) {
    if (overflow) return;
    count += data.length;
    if (count > limit) {
      overflow = true;
      return;
    }
    var c = _crc;
    for (final byte in data) {
      c = _crcTable[(c ^ byte) & 0xFF] ^ (c >> 8);
    }
    _crc = c;
    if (keep) _kept.add(data);
  }

  @override
  void close() {}

  Uint8List bytes() => _kept.takeBytes();
}

final List<int> _crcTable = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
  }
  return c;
}, growable: false);
