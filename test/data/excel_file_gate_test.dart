import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:finsoft_rating/application/ports/app_failure.dart';
import 'package:finsoft_rating/application/ports/clock.dart';
import 'package:finsoft_rating/application/ports/file_store.dart';
import 'package:finsoft_rating/data/excel/excel_file_gate.dart';
import 'package:finsoft_rating/data/excel/excel_gate_failure.dart';
import 'package:finsoft_rating/data/files/local_file_store.dart';
import 'package:finsoft_rating/data/isolates/killable_isolate.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rating_core/rating_core.dart';

final class _FixedClock implements Clock {
  _FixedClock(this.now);
  DateTime now;
  @override
  DateTime nowUtc() => now;
}

/// Every temp folder is deleted after the test.
Directory _tempDir() {
  final dir = Directory.systemTemp.createTempSync('finsoft_s18_');
  addTearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });
  return dir;
}

T _ok<T>(Result<T, AppFailure> r) => switch (r) {
  Ok(:final value) => value,
  Err(:final error) => throw StateError('expected Ok, got $error'),
};

Matcher _gateFails(ExcelGateFailureCode code) => isA<Err<Object?, AppFailure>>()
    .having((e) => (e.error as ExcelGateFailure).code, 'code', code);

Uint8List _fixture(String name) =>
    File('test/fixtures/$name').readAsBytesSync();

int _u16(List<int> b, int o) => b[o] | (b[o + 1] << 8);
int _u32(List<int> b, int o) => _u16(b, o) | (_u16(b, o + 2) << 16);

void _put32(List<int> b, int o, int v) {
  for (var i = 0; i < 4; i++) {
    b[o + i] = (v >> (8 * i)) & 0xFF;
  }
}

/// Offsets of every occurrence of [needle] in [haystack].
List<int> _find(List<int> haystack, List<int> needle) => [
  for (var i = 0; i <= haystack.length - needle.length; i++)
    if (() {
      for (var j = 0; j < needle.length; j++) {
        if (haystack[i + j] != needle[j]) return false;
      }
      return true;
    }())
      i,
];

/// Replaces an entry name (same length) in both zip headers.
Uint8List _renameEntry(Uint8List bytes, String from, String to) {
  assert(from.length == to.length, 'same length keeps offsets valid');
  final out = Uint8List.fromList(bytes);
  for (final at in _find(out, from.codeUnits)) {
    final isLocal = at >= 30 && _u32(out, at - 30) == 0x04034b50;
    final isCentral = at >= 46 && _u32(out, at - 46) == 0x02014b50;
    if (isLocal || isCentral) out.setRange(at, at + to.length, to.codeUnits);
  }
  return out;
}

void main() {
  late Directory root;
  late String tempRoot;
  late LocalFileStore store;
  late ExcelFileGate gate;
  final clock = _FixedClock(DateTime.utc(2026, 12, 6, 12));

  setUp(() {
    root = _tempDir();
    tempRoot = p.join(root.path, 'staging');
    store = LocalFileStore(clock);
    gate = ExcelFileGate(store);
  });

  String writeSource(String name, List<int> bytes) {
    final file = File(p.join(root.path, 'user', name))
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes);
    return file.path;
  }

  List<String> stagedLeftovers() {
    final dir = Directory(tempRoot);
    return dir.existsSync()
        ? dir.listSync().map((e) => p.basename(e.path)).toList()
        : const [];
  }

  Future<Result<StagedSpreadsheet, AppFailure>> run(
    String name,
    List<int> bytes, {
    ExcelGateConfig config = const ExcelGateConfig(),
  }) => gate.stageAndValidate(
    writeSource(name, bytes),
    tempRootDir: tempRoot,
    config: config,
  );

  group('LocalFileStore', () {
    test(
      'stages a private copy with the SHA-256 of the copied bytes',
      () async {
        final bytes = _fixture('finsoft_mock_basic.xlsx');
        final source = writeSource('day.xlsx', bytes);

        final staged = _ok(
          await store.stageCopyToPrivateTemp(source, tempRootDir: tempRoot),
        );

        expect(staged.tempPath, isNot(source));
        expect(p.isWithin(tempRoot, staged.tempPath), isTrue);
        expect(File(staged.tempPath).readAsBytesSync(), bytes);
        expect(staged.sha256, sha256.convert(bytes).toString());
        expect(staged.byteSize, bytes.length);
        expect(stagedLeftovers(), [p.basename(staged.tempPath)]); // no .part
      },
    );

    test('a copy past maxBytes fails tooLarge and leaves nothing', () async {
      final source = writeSource('big.xlsx', List<int>.filled(5000, 7));

      final result = await store.stageCopyToPrivateTemp(
        source,
        tempRootDir: tempRoot,
        maxBytes: 4096,
      );

      expect(
        result,
        isA<Err<Object?, AppFailure>>().having(
          (e) => (e.error as FileStoreFailure).code,
          'code',
          FileStoreFailureCode.tooLarge,
        ),
      );
      expect(stagedLeftovers(), isEmpty);
    });

    test('a missing source fails sourceMissing', () async {
      final result = await store.stageCopyToPrivateTemp(
        p.join(root.path, 'nope.xlsx'),
        tempRootDir: tempRoot,
      );
      expect(
        (result as Err<StagedFile, AppFailure>).error,
        isA<FileStoreFailure>().having(
          (f) => f.code,
          'code',
          FileStoreFailureCode.sourceMissing,
        ),
      );
    });

    test(
      'archive copies are verified and never overwrite (_v2, _v3)',
      () async {
        final source = writeSource(
          'day.xlsx',
          _fixture('finsoft_mock_basic.xlsx'),
        );
        final archive = p.join(root.path, 'archive');

        final names = <String>[];
        for (var i = 0; i < 3; i++) {
          final a = _ok(
            await store.archiveFileImmutable(source, archive, 'Reytinq.xlsx'),
          );
          names.add(p.basename(a.tempPath));
          expect(
            a.sha256,
            sha256.convert(File(source).readAsBytesSync()).toString(),
          );
        }

        expect(names, ['Reytinq.xlsx', 'Reytinq_v2.xlsx', 'Reytinq_v3.xlsx']);
        expect(
          Directory(archive).listSync().map((e) => p.basename(e.path)).toSet(),
          names.toSet(),
        );
      },
    );

    test('archive refuses an unsafe target name', () async {
      final source = writeSource('day.xlsx', [1, 2, 3]);
      for (final bad in ['', '../x.xlsx', r'a\b.xlsx', 'a/b.xlsx']) {
        expect(
          await store.archiveFileImmutable(source, root.path, bad),
          isA<Err<Object?, AppFailure>>(),
          reason: bad,
        );
      }
    });

    test('sha256OfFile hashes the bytes on disk; a missing file fails '
        'sourceMissing', () async {
      final file = File(p.join(root.path, 'h.bin'))
        ..writeAsBytesSync([1, 2, 3]);
      expect(
        (await store.sha256OfFile(file.path) as Ok<String, AppFailure>).value,
        sha256.convert([1, 2, 3]).toString(),
      );
      final missing = await store.sha256OfFile(p.join(root.path, 'no.bin'));
      expect(
        (missing as Err<String, AppFailure>).error,
        isA<FileStoreFailure>().having(
          (f) => f.code,
          'code',
          FileStoreFailureCode.sourceMissing,
        ),
      );
    });

    test('deleteTempFile ignores a missing file', () async {
      await store.deleteTempFile(p.join(root.path, 'gone.xlsx'));
    });

    test('startup sweep deletes staged files older than 24 h only', () async {
      Directory(tempRoot).createSync(recursive: true);
      File touch(String name, DateTime modified) => File(p.join(tempRoot, name))
        ..writeAsStringSync('x')
        ..setLastModifiedSync(modified);
      final old = touch(
        '0b7c5a52-6f3e-4d1a-9a4e-1f2a3b4c5d6e.xlsx',
        clock.now.subtract(const Duration(hours: 25)),
      );
      final oldPart = touch(
        '1b7c5a52-6f3e-4d1a-9a4e-1f2a3b4c5d6e.part',
        clock.now.subtract(const Duration(hours: 30)),
      );
      final fresh = touch(
        '2b7c5a52-6f3e-4d1a-9a4e-1f2a3b4c5d6e.xlsx',
        clock.now.subtract(const Duration(hours: 1)),
      );
      final foreign = touch(
        'notes.txt',
        clock.now.subtract(const Duration(days: 9)),
      );

      expect(await store.removeStaleStagedFiles(tempRoot), 2);
      expect(old.existsSync(), isFalse);
      expect(oldPart.existsSync(), isFalse);
      expect(fresh.existsSync(), isTrue);
      expect(foreign.existsSync(), isTrue);
    });
  });

  group('runInKillableIsolate', () {
    test('returns the computed value', () async {
      final r = await runInKillableIsolate(
        () => 6 * 7,
        timeout: const Duration(seconds: 10),
      );
      expect(_ok(r), 42);
    });

    test('an exception in the worker is a typed crash', () async {
      final r = await runInKillableIsolate<int>(
        () => throw const FormatException('boom'),
        timeout: const Duration(seconds: 10),
      );
      expect(
        (r as Err<int, IsolateRunFailure>).error.code,
        IsolateRunFailureCode.crashed,
      );
    });

    test('a timed-out worker is really killed', () async {
      final heartbeat = File(p.join(root.path, 'heartbeat.txt'));
      final path = heartbeat.path;

      // One byte appended per beat: a kill can never leave a torn value.
      final r = await runInKillableIsolate<int>(() {
        while (true) {
          File(path).writeAsStringSync('.', mode: FileMode.append);
          sleep(const Duration(milliseconds: 2));
        }
      }, timeout: const Duration(milliseconds: 300));

      final failure = (r as Err<int, IsolateRunFailure>).error;
      expect(failure.code, IsolateRunFailureCode.timeout, reason: '$failure');
      expect(failure.detailCode, 'killed');
      final before = heartbeat.lengthSync();
      expect(before, greaterThan(0)); // it did run
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(heartbeat.lengthSync(), before); // and then stopped
    });
  });

  group('ExcelFileGate', () {
    test(
      'finsoft_mock_basic.xlsx passes, staged privately with SHA-256',
      () async {
        final bytes = _fixture('finsoft_mock_basic.xlsx');
        final source = writeSource('Satis.XLSX', bytes); // case-insensitive

        final staged = _ok(
          await gate.stageAndValidate(source, tempRootDir: tempRoot),
        );

        expect(staged.tempCopyPath, isNot(source));
        expect(p.isWithin(tempRoot, staged.tempCopyPath), isTrue);
        expect(staged.sha256, sha256.convert(bytes).toString());
        expect(staged.byteSize, bytes.length);
        expect(staged.entryCount, 7);
        expect(File(source).readAsBytesSync(), bytes); // source untouched
      },
    );

    final rejections =
        <(String, String, List<int> Function(), ExcelGateFailureCode)>[
          (
            'macro .xlsm',
            'm.xlsm',
            () => _fixture('hostile_macro.xlsm'),
            ExcelGateFailureCode.extensionNotXlsx,
          ),
          (
            'macro renamed .xlsx',
            'm.xlsx',
            () => _fixture('hostile_macro_as_xlsx.xlsx'),
            ExcelGateFailureCode.macroNotAllowed,
          ),
          (
            '.xlsm bytes renamed .xlsx',
            'n.xlsx',
            () => _fixture('hostile_macro.xlsm'),
            ExcelGateFailureCode.macroNotAllowed,
          ),
          (
            'legacy .xls',
            'l.xls',
            () => _fixture('hostile_legacy.xls'),
            ExcelGateFailureCode.extensionNotXlsx,
          ),
          (
            'legacy bytes renamed .xlsx',
            'l.xlsx',
            () => _fixture('hostile_legacy.xls'),
            ExcelGateFailureCode.passwordProtectedOrLegacy,
          ),
          (
            'corrupt',
            'c.xlsx',
            () => _fixture('hostile_corrupt.xlsx'),
            ExcelGateFailureCode.corruptOrInvalidXlsx,
          ),
          (
            'encrypted',
            'e.xlsx',
            () => _fixture('hostile_encrypted.xlsx'),
            ExcelGateFailureCode.passwordProtectedOrLegacy,
          ),
          (
            'zip bomb',
            'b.xlsx',
            () => _fixture('hostile_zip_bomb.xlsx'),
            ExcelGateFailureCode.zipBombOrOversized,
          ),
          (
            'external link',
            'x.xlsx',
            () => _fixture('hostile_external_link.xlsx'),
            ExcelGateFailureCode.externalLinksNotAllowed,
          ),
          (
            '.csv',
            'day.csv',
            () => 'Date,Employee\n'.codeUnits,
            ExcelGateFailureCode.extensionNotXlsx,
          ),
          (
            'no extension',
            'day',
            () => _fixture('finsoft_mock_basic.xlsx'),
            ExcelGateFailureCode.extensionNotXlsx,
          ),
          (
            'zero bytes',
            'z.xlsx',
            () => const <int>[],
            ExcelGateFailureCode.fileEmpty,
          ),
          (
            'plain text named .xlsx',
            't.xlsx',
            () => 'hello'.codeUnits,
            ExcelGateFailureCode.corruptOrInvalidXlsx,
          ),
          (
            'parent-dir entry name',
            'u.xlsx',
            () => _renameEntry(
              _fixture('finsoft_mock_basic.xlsx'),
              'xl/styles.xml',
              '../styles.xml',
            ),
            ExcelGateFailureCode.corruptOrInvalidXlsx,
          ),
          (
            'backslash entry name',
            'v.xlsx',
            () => _renameEntry(
              _fixture('finsoft_mock_basic.xlsx'),
              'xl/styles.xml',
              r'xl\styles.xml',
            ),
            ExcelGateFailureCode.corruptOrInvalidXlsx,
          ),
          (
            'absolute entry name',
            'w.xlsx',
            () => _renameEntry(
              _fixture('finsoft_mock_basic.xlsx'),
              'xl/styles.xml',
              '/x/styles.xml',
            ),
            ExcelGateFailureCode.corruptOrInvalidXlsx,
          ),
          (
            'missing xl/workbook.xml',
            'y.xlsx',
            () => _renameEntry(
              _fixture('finsoft_mock_basic.xlsx'),
              'xl/workbook.xml',
              'xl/workbook.xmz',
            ),
            ExcelGateFailureCode.corruptOrInvalidXlsx,
          ),
        ];

    for (final (label, name, bytes, code) in rejections) {
      test(
        'rejects $label as ${code.name} and leaves no staged file',
        () async {
          expect(await run(name, bytes()), _gateFails(code));
          expect(stagedLeftovers(), isEmpty);
        },
      );
    }

    test('a zip-bomb entry that lies about its size is caught while '
        'inflating', () async {
      final bytes = Uint8List.fromList(_fixture('hostile_zip_bomb.xlsx'));
      for (final at in _find(bytes, 'customXml/padding.xml'.codeUnits)) {
        if (_u32(bytes, at - 30) == 0x04034b50) {
          _put32(bytes, at - 30 + 22, 1000000);
        }
        if (_u32(bytes, at - 46) == 0x02014b50) {
          _put32(bytes, at - 46 + 24, 1000000);
        }
      }
      final result = await run('lie.xlsx', bytes);
      expect(result, _gateFails(ExcelGateFailureCode.zipBombOrOversized));
      expect(
        (result as Err<StagedSpreadsheet, AppFailure>).error.detailCode,
        'size_mismatch',
      );
      expect(stagedLeftovers(), isEmpty);
    });

    test('a changed byte in a stored part fails the CRC check', () async {
      final bytes = Uint8List.fromList(_fixture('finsoft_mock_basic.xlsx'));
      final at = _find(bytes, '<sheets>'.codeUnits).single;
      bytes[at + 1] = 'S'.codeUnitAt(0);
      final result = await run('crc.xlsx', bytes);
      expect(result, _gateFails(ExcelGateFailureCode.corruptOrInvalidXlsx));
      expect(
        (result as Err<StagedSpreadsheet, AppFailure>).error.detailCode,
        'crc_mismatch',
      );
    });

    test('a zip with an encrypted entry is refused', () async {
      final bytes = Uint8List.fromList(_fixture('finsoft_mock_basic.xlsx'));
      for (final at in _find(bytes, 'xl/styles.xml'.codeUnits)) {
        if (_u32(bytes, at - 46) == 0x02014b50) bytes[at - 46 + 8] |= 1;
        if (_u32(bytes, at - 30) == 0x04034b50) bytes[at - 30 + 6] |= 1;
      }
      expect(
        await run('enc.xlsx', bytes),
        _gateFails(ExcelGateFailureCode.passwordProtectedOrLegacy),
      );
    });

    test(
      'a file over maxFileBytes is refused before it is fully copied',
      () async {
        final result = await run(
          'big.xlsx',
          _fixture('finsoft_mock_basic.xlsx'),
          config: const ExcelGateConfig(maxFileBytes: 1024),
        );
        expect(result, _gateFails(ExcelGateFailureCode.fileTooLarge));
        expect(stagedLeftovers(), isEmpty);
      },
    );

    test('more entries than maxZipEntries is refused', () async {
      expect(
        await run(
          'many.xlsx',
          _fixture('finsoft_mock_basic.xlsx'),
          config: const ExcelGateConfig(maxZipEntries: 3),
        ),
        _gateFails(ExcelGateFailureCode.zipBombOrOversized),
      );
    });

    test(
      'an inspection that runs too long is killed, refused and cleaned up',
      () async {
        final slowGate = ExcelFileGate(
          store,
          inspector: (path, config) {
            while (true) {
              sleep(const Duration(milliseconds: 5));
            }
          },
        );

        final result = await slowGate.stageAndValidate(
          writeSource('slow.xlsx', _fixture('finsoft_mock_basic.xlsx')),
          tempRootDir: tempRoot,
          config: const ExcelGateConfig(timeout: Duration(milliseconds: 300)),
        );

        expect(result, _gateFails(ExcelGateFailureCode.inspectionTimeout));
        expect(stagedLeftovers(), isEmpty);
      },
    );

    test('an inspector that throws fails closed and is cleaned up', () async {
      final brokenGate = ExcelFileGate(
        store,
        inspector: (path, config) => throw StateError('bug'),
      );
      expect(
        await brokenGate.stageAndValidate(
          writeSource('bug.xlsx', _fixture('finsoft_mock_basic.xlsx')),
          tempRootDir: tempRoot,
        ),
        _gateFails(ExcelGateFailureCode.inspectionFailed),
      );
      expect(stagedLeftovers(), isEmpty);
    });

    test('every normal S17 workbook fixture passes', () async {
      for (final name in [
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
      ]) {
        final r = await run(name, _fixture(name));
        expect(r, isA<Ok<Object?, Object?>>(), reason: name);
      }
    });
  });
}
