import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:rating_core/rating_core.dart';
import 'package:uuid/uuid.dart';

import '../../application/ports/app_failure.dart';
import '../../application/ports/clock.dart';
import '../../application/ports/file_store.dart';

/// [FileStore] on the local file system. Staged copies are named
/// `<uuid v4><original extension>` and written as `<uuid v4>.part` first, so
/// a half-written copy is never mistaken for a finished one.
final class LocalFileStore implements FileStore {
  /// Creates a [LocalFileStore]; [nextId] defaults to UUID v4.
  LocalFileStore(this._clock, {String Function()? nextId})
    : _nextId = nextId ?? const Uuid().v4;

  final Clock _clock;
  final String Function() _nextId;

  static final RegExp _stagedName = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}'
    r'(\.[A-Za-z0-9]{1,8})?$',
  );

  @override
  Future<Result<StagedFile, AppFailure>> stageCopyToPrivateTemp(
    String sourcePath, {
    required String tempRootDir,
    int? maxBytes,
  }) async {
    if (sourcePath.trim().isEmpty || tempRootDir.trim().isEmpty) {
      return _fail(FileStoreFailureCode.invalidInput, 'path');
    }
    if (!File(sourcePath).existsSync()) {
      return _fail(FileStoreFailureCode.sourceMissing, 'not_found');
    }
    final id = _nextId();
    final ext = p.extension(sourcePath).toLowerCase();
    final partPath = p.join(tempRootDir, '$id.part');
    final finalPath = p.join(tempRootDir, ext.isEmpty ? id : '$id$ext');
    try {
      await Directory(tempRootDir).create(recursive: true);
      final copied = await _copyHashing(sourcePath, partPath, maxBytes);
      if (copied == null) {
        await _deleteQuietly(partPath);
        return _fail(FileStoreFailureCode.tooLarge, 'max_bytes');
      }
      await File(partPath).rename(finalPath);
      return Ok(
        StagedFile(
          tempPath: finalPath,
          sha256: copied.sha256,
          byteSize: copied.size,
        ),
      );
    } on FileSystemException catch (e) {
      await _deleteQuietly(partPath);
      await _deleteQuietly(finalPath);
      return _fail(FileStoreFailureCode.copyFailed, _fsCode(e), e);
    }
  }

  @override
  Future<Result<String, AppFailure>> sha256OfFile(String path) async {
    if (!File(path).existsSync()) {
      return _fail(FileStoreFailureCode.sourceMissing, 'not_found');
    }
    try {
      return Ok(await _sha256Of(path));
    } on FileSystemException catch (e) {
      return _fail(FileStoreFailureCode.readFailed, _fsCode(e), e);
    }
  }

  @override
  Future<Result<StagedFile, AppFailure>> archiveFileImmutable(
    String sourcePath,
    String archiveDir,
    String targetFileName,
  ) async {
    final name = targetFileName.trim();
    if (name.isEmpty ||
        name != p.basename(name) ||
        name.contains('/') ||
        name.contains(r'\') ||
        name == '.' ||
        name == '..') {
      return _fail(FileStoreFailureCode.invalidInput, 'target_file_name');
    }
    if (!File(sourcePath).existsSync()) {
      return _fail(FileStoreFailureCode.sourceMissing, 'not_found');
    }
    final partPath = p.join(archiveDir, '${_nextId()}.part');
    try {
      await Directory(archiveDir).create(recursive: true);
      final sourceDigest = await _sha256Of(sourcePath);
      final copied = (await _copyHashing(sourcePath, partPath, null))!;
      if (copied.sha256 != sourceDigest) {
        await _deleteQuietly(partPath);
        return _fail(FileStoreFailureCode.hashMismatch, 'archive_copy');
      }
      // Never overwrite: the first free name of name, name_v2, name_v3...
      // The app is the only writer of its archive folder, so check-then-
      // rename does not race.
      final target = _firstFreeName(archiveDir, name);
      await File(partPath).rename(target);
      return Ok(
        StagedFile(
          tempPath: target,
          sha256: copied.sha256,
          byteSize: copied.size,
        ),
      );
    } on FileSystemException catch (e) {
      await _deleteQuietly(partPath);
      return _fail(FileStoreFailureCode.copyFailed, _fsCode(e), e);
    }
  }

  @override
  Future<void> deleteTempFile(String tempPath) => _deleteQuietly(tempPath);

  @override
  Future<int> removeStaleStagedFiles(
    String tempRootDir, {
    Duration maxAge = const Duration(hours: 24),
  }) async {
    final dir = Directory(tempRootDir);
    final List<FileSystemEntity> entities;
    try {
      if (!dir.existsSync()) return 0;
      entities = dir.listSync();
    } on FileSystemException {
      return 0; // Nothing listed, nothing deleted; retried next start.
    }
    final now = _clock.nowUtc();
    var deleted = 0;
    for (final file in entities.whereType<File>()) {
      // Only names this store creates; anything else is not ours to delete.
      if (!_stagedName.hasMatch(p.basename(file.path))) continue;
      try {
        if (now.difference(file.lastModifiedSync()) > maxAge) {
          await file.delete();
          deleted++;
        }
      } on FileSystemException {
        continue; // Counted as not deleted; retried next start.
      }
    }
    return deleted;
  }

  @override
  Future<Result<String, AppFailure>> renameNoOverwrite(
    String path,
    String newBaseName,
  ) async {
    final base = newBaseName.trim();
    if (base.isEmpty ||
        base != newBaseName ||
        base.contains('/') ||
        base.contains(r'\') ||
        base.endsWith('.')) {
      return _fail(FileStoreFailureCode.invalidInput, 'base_name');
    }
    final file = File(path);
    if (!file.existsSync()) {
      return _fail(FileStoreFailureCode.sourceMissing, 'not_found');
    }
    final dir = p.dirname(path);
    if (p.basename(path) == '$base.xlsx') return Ok(path);
    var target = p.join(dir, '$base.xlsx');
    for (var k = 2; File(target).existsSync(); k++) {
      target = p.join(dir, '${base}_$k.xlsx');
    }
    try {
      await file.rename(target);
      return Ok(target);
    } on FileSystemException catch (e) {
      return _fail(FileStoreFailureCode.copyFailed, _fsCode(e), e);
    }
  }

  @override
  Future<int> removeLeftoverExportTemps(String dir) async {
    final List<FileSystemEntity> entities;
    try {
      final folder = Directory(dir);
      if (!folder.existsSync()) return 0;
      entities = folder.listSync();
    } on FileSystemException {
      return 0; // Retried next start.
    }
    var deleted = 0;
    for (final file in entities.whereType<File>()) {
      // Only the exporter's own temp names (`<final name>.xlsx.tmp`).
      if (!file.path.endsWith('.xlsx.tmp')) continue;
      try {
        await file.delete();
        deleted++;
      } on FileSystemException {
        continue;
      }
    }
    return deleted;
  }

  static String _firstFreeName(String dir, String name) {
    final ext = p.extension(name);
    final stem = p.basenameWithoutExtension(name);
    var candidate = p.join(dir, name);
    for (var v = 2; File(candidate).existsSync(); v++) {
      candidate = p.join(dir, '${stem}_v$v$ext');
    }
    return candidate;
  }

  /// Streams [from] into [to] while hashing; `null` once more than
  /// [maxBytes] would be written (the caller deletes [to]).
  static Future<({String sha256, int size})?> _copyHashing(
    String from,
    String to,
    int? maxBytes,
  ) async {
    final digestSink = _DigestSink();
    final hasher = sha256.startChunkedConversion(digestSink);
    final out = File(to).openWrite();
    var size = 0;
    var tooLarge = false;
    try {
      await for (final chunk in File(from).openRead()) {
        size += chunk.length;
        if (maxBytes != null && size > maxBytes) {
          tooLarge = true;
          break;
        }
        hasher.add(chunk);
        out.add(chunk);
      }
      await out.flush();
    } finally {
      await out.close();
    }
    if (tooLarge) return null;
    hasher.close();
    return (sha256: digestSink.value.toString(), size: size);
  }

  static Future<String> _sha256Of(String path) async =>
      (await sha256.bind(File(path).openRead()).first).toString();

  static Future<void> _deleteQuietly(String path) async {
    try {
      final f = File(path);
      if (f.existsSync()) await f.delete();
    } on FileSystemException {
      return; // Best effort; the startup sweep removes leftovers.
    }
  }

  static String _fsCode(FileSystemException e) =>
      'file_system_${e.osError?.errorCode ?? 'unknown'}';

  static Err<T, AppFailure> _fail<T>(
    FileStoreFailureCode code,
    String detail, [
    Object? cause,
  ]) => Err(FileStoreFailure(code: code, detailCode: detail, cause: cause));
}

final class _DigestSink implements Sink<Digest> {
  late Digest value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}
