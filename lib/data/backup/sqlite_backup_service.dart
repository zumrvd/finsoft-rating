import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:rating_core/rating_core.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../application/ports/actor.dart';
import '../../application/ports/app_failure.dart';
import '../../application/ports/backup_service.dart';
import '../../application/ports/clock.dart';
import '../audit/audit_log_service.dart';
import '../db/app_database.dart';
import '../db/db_failure.dart';
import '../db/db_integrity_checker.dart';

/// [BackupService] built on SQLite `VACUUM INTO`, which writes a consistent
/// snapshot of the live (WAL) database without a raw file copy. Every new
/// file is staged as `.tmp`, verified, then renamed into place.
final class SqliteBackupService implements BackupService {
  /// Creates a [SqliteBackupService] for the live database [_db].
  SqliteBackupService(this._db, this._audit, this._clock);

  /// Default number of most recent backup days kept by retention.
  static const int defaultKeepDaily = 30;

  static final RegExp _namePattern = RegExp(
    r'^finsoft_rating_(\d{4})(\d{2})(\d{2})_(\d{2})(\d{2})(\d{2})_(\d{3})\.db$',
  );
  static final RegExp _reasonCode = RegExp(r'^[a-z][a-z0-9_]{0,63}$');

  final AppDatabase _db;
  final AuditLogService _audit;
  final Clock _clock;

  /// Backup file name for the UTC instant [utc]:
  /// `finsoft_rating_YYYYMMDD_HHMMSS_mmm.db`.
  static String fileNameFor(DateTime utc) {
    final t = utc.toUtc();
    String two(int v) => v.toString().padLeft(2, '0');
    return 'finsoft_rating_${t.year.toString().padLeft(4, '0')}'
        '${two(t.month)}${two(t.day)}_${two(t.hour)}${two(t.minute)}'
        '${two(t.second)}_${t.millisecond.toString().padLeft(3, '0')}.db';
  }

  /// Parses a backup file name back to its UTC instant; `null` for any other
  /// name, including impossible dates.
  static DateTime? parseFileName(String name) {
    final m = _namePattern.firstMatch(name);
    if (m == null) return null;
    final parts = [for (var i = 1; i <= 7; i++) int.parse(m.group(i)!)];
    final t = DateTime.utc(
      parts[0],
      parts[1],
      parts[2],
      parts[3],
      parts[4],
      parts[5],
      parts[6],
    );
    // DateTime silently rolls over (Feb 30 -> Mar 2); reject that.
    return fileNameFor(t) == name ? t : null;
  }

  /// Returns the backup names to delete under the retention policy: keep the
  /// newest backup of each of the [keepDaily] most recent days, the first
  /// backup of every month (kept forever), and always the newest backup.
  /// Names that are not backup names are never selected.
  static List<String> selectForPruning(
    List<String> fileNames, {
    int keepDaily = defaultKeepDaily,
  }) {
    final dated = <String, DateTime>{
      for (final n in fileNames) n: ?parseFileName(n),
    };
    if (dated.isEmpty) return const [];
    final byTime = dated.keys.toList()
      ..sort((a, b) => dated[a]!.compareTo(dated[b]!));

    final keep = <String>{byTime.last};
    final newestOfDay = <String, String>{};
    final firstOfMonth = <String, String>{};
    for (final n in byTime) {
      final t = dated[n]!;
      final day = n.substring(15, 23); // YYYYMMDD
      final month = '${t.year}-${t.month}';
      newestOfDay[day] = n; // ascending order: last write is the newest
      firstOfMonth.putIfAbsent(month, () => n);
    }
    final days = newestOfDay.keys.toList()..sort();
    for (final day in days.reversed.take(keepDaily)) {
      keep.add(newestOfDay[day]!);
    }
    keep.addAll(firstOfMonth.values);
    return [
      for (final n in byTime)
        if (!keep.contains(n)) n,
    ];
  }

  @override
  Future<Result<BackupResult, AppFailure>> createBackup({
    required String backupDir,
    String? secondaryBackupDir,
    required String reasonCode,
    required Actor actor,
  }) async {
    if (!_reasonCode.hasMatch(reasonCode)) {
      return const Err(
        BackupFailure(
          code: BackupFailureCode.invalidInput,
          detailCode: 'reason_code',
        ),
      );
    }
    if (backupDir.trim().isEmpty ||
        (secondaryBackupDir != null && secondaryBackupDir.trim().isEmpty)) {
      return const Err(
        BackupFailure(code: BackupFailureCode.invalidInput, detailCode: 'dir'),
      );
    }

    final name = fileNameFor(_clock.nowUtc());
    final finalPath = p.join(backupDir, name);
    final tmpPath = '$finalPath.tmp';
    String? failure;
    try {
      await Directory(backupDir).create(recursive: true);
      if (File(finalPath).existsSync()) {
        failure = 'name_exists'; // never overwrite
      } else {
        await _deleteIfExists(tmpPath);
        await _db.customStatement('VACUUM INTO ?;', [tmpPath]);
        final verified = await verifyBackupFile(tmpPath);
        if (verified case Err(:final error)) {
          await _deleteIfExists(tmpPath);
          failure = 'verification_failed_${error.detailCode}';
        } else {
          await File(tmpPath).rename(finalPath);
        }
      }
    } on FileSystemException catch (e) {
      failure = 'file_system_${e.osError?.errorCode ?? 'unknown'}';
    } on SqliteException catch (e) {
      failure = 'sqlite_${e.extendedResultCode}';
    }
    if (failure != null) {
      await _deleteIfExistsQuietly(tmpPath);
      return _failed(
        BackupFailureCode.backupFailed,
        failure,
        reasonCode,
        actor,
      );
    }

    final bytes = await File(finalPath).readAsBytes();
    final digest = sha256.convert(bytes).toString();

    String? secondaryPath;
    String? secondaryFailure;
    if (secondaryBackupDir != null) {
      switch (await _copyVerified(finalPath, secondaryBackupDir, digest)) {
        case Ok(:final value):
          secondaryPath = value;
        case Err(:final error):
          secondaryFailure = error;
      }
    }

    final pruned = await _prune(backupDir);
    if (secondaryPath != null) await _prune(secondaryBackupDir!);

    try {
      // Basename, hash, size and counts only: no folder paths.
      await _audit.append(
        actorId: actor.id,
        actorRole: actor.role,
        actionCode: 'backup_created',
        entityType: 'backup',
        entityId: name,
        metadata: <String, Object?>{
          'file_name': name,
          'sha256': digest,
          'size_bytes': bytes.length,
          'reason_code': reasonCode,
          'secondary_copied': secondaryPath != null,
          'pruned_count': pruned.deleted.length,
          'prune_failed_count': pruned.failedCount,
        },
      );
    } on DbFailure catch (e) {
      return Err(
        BackupFailure(
          code: BackupFailureCode.backupFailed,
          detailCode: 'audit_${e.detailCode}',
          cause: e,
        ),
      );
    } on SqliteException catch (e) {
      return Err(
        BackupFailure(
          code: BackupFailureCode.backupFailed,
          detailCode: 'audit_sqlite_${e.extendedResultCode}',
          cause: e,
        ),
      );
    }

    if (secondaryFailure != null) {
      return _failed(
        BackupFailureCode.secondaryCopyFailed,
        secondaryFailure,
        reasonCode,
        actor,
      );
    }
    return Ok(
      BackupResult(
        backupPath: finalPath,
        sha256: digest,
        sizeBytes: bytes.length,
        secondaryPath: secondaryPath,
        prunedFileNames: pruned.deleted,
      ),
    );
  }

  @override
  Future<Result<List<BackupInfo>, AppFailure>> listBackups(
    String backupDir,
  ) async {
    final dir = Directory(backupDir);
    try {
      if (!dir.existsSync()) return const Ok(<BackupInfo>[]);
      final infos = <BackupInfo>[];
      for (final entity in dir.listSync().whereType<File>()) {
        final name = p.basename(entity.path);
        final createdAt = parseFileName(name);
        if (createdAt == null) continue;
        final verified = await verifyBackupFile(entity.path);
        infos.add(
          BackupInfo(
            fileName: name,
            createdAt: createdAt,
            sizeBytes: entity.lengthSync(),
            isVerified: verified is Ok,
          ),
        );
      }
      infos.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return Ok(infos);
    } on FileSystemException catch (e) {
      return Err(
        BackupFailure(
          code: BackupFailureCode.invalidInput,
          detailCode: 'file_system_${e.osError?.errorCode ?? 'unknown'}',
          cause: e,
        ),
      );
    }
  }

  /// Checks, without changing the file: integrity (read-only), schema
  /// version, then a scratch copy opened as a full [AppDatabase] (pragmas,
  /// triggers by content) with a valid audit chain and tail anchor.
  @override
  Future<Result<void, AppFailure>> verifyBackupFile(String backupPath) async {
    Err<void, AppFailure> invalid(String detail, [Object? cause]) => Err(
      BackupFailure(
        code: BackupFailureCode.backupInvalid,
        detailCode: detail,
        cause: cause,
      ),
    );

    if (!File(backupPath).existsSync()) return invalid('missing');
    if (DbIntegrityChecker.checkFile(backupPath) case Err(:final error)) {
      return invalid(error.detailCode ?? 'integrity', error);
    }
    final version = _readUserVersion(backupPath);
    if (version != AppDatabase.currentSchemaVersion) {
      return invalid('schema_version_$version');
    }

    final scratchDir = Directory.systemTemp.createTempSync('finsoft_verify_');
    AppDatabase? scratch;
    try {
      final copy = await File(
        backupPath,
      ).copy(p.join(scratchDir.path, 'verify.db'));
      scratch = AppDatabase.openFile(copy);
      await scratch.select(scratch.appMeta).getSingle();
      final chain = await AuditLogService(scratch).verifyChain();
      if (!chain.isValid) {
        return invalid(
          chain.tailAnchorMatched ? 'audit_chain_broken' : 'audit_tail_anchor',
        );
      }
      return const Ok(null);
    } on DbFailure catch (e) {
      return invalid(e.detailCode ?? e.code.name, e);
    } on SqliteException catch (e) {
      return invalid('sqlite_${e.extendedResultCode}', e);
    } on StateError catch (e) {
      // getSingle() on a missing app_meta row.
      return invalid('app_meta_missing', e);
    } on FileSystemException catch (e) {
      return invalid('file_system_${e.osError?.errorCode ?? 'unknown'}', e);
    } finally {
      await scratch?.close();
      scratchDir.deleteSync(recursive: true);
    }
  }

  @override
  Future<Result<void, AppFailure>> restoreBackup({
    required String backupPath,
    required String liveDbPath,
    required Future<void> Function() closeLiveDb,
    required Actor actor,
  }) async {
    // 1. Never touch the live database for a backup that does not verify.
    final verified = await verifyBackupFile(backupPath);
    if (verified case Err(:final error)) return Err(error);
    final backupDigest = sha256
        .convert(await File(backupPath).readAsBytes())
        .toString();

    // 2. Close the live handle.
    await closeLiveDb();

    // 3. Pre-restore safety copy (kept; never deleted automatically).
    final stamp = fileNameFor(
      _clock.nowUtc(),
    ).replaceFirst('finsoft_rating_', '').replaceFirst('.db', '');
    final safetyPath = '$liveDbPath.pre_restore_$stamp.db';
    final hadLive = File(liveDbPath).existsSync();
    try {
      if (hadLive) {
        await File(liveDbPath).copy(safetyPath);
        if (File('$liveDbPath-wal').existsSync()) {
          await File('$liveDbPath-wal').copy('$safetyPath-wal');
        }
      }
    } on FileSystemException catch (e) {
      // Live file is still untouched.
      return Err(
        BackupFailure(
          code: BackupFailureCode.restoreFailed,
          detailCode: 'safety_copy_${e.osError?.errorCode ?? 'unknown'}',
          cause: e,
        ),
      );
    }

    // 4 + 5. Replace atomically, then reopen and verify everything.
    final tmpPath = '$liveDbPath.restore.tmp';
    AppDatabase? restored;
    String? failure;
    try {
      await File(backupPath).copy(tmpPath);
      await _deleteSidecars(liveDbPath);
      await File(tmpPath).rename(liveDbPath);

      restored = AppDatabase.openFile(File(liveDbPath), nowUtc: _clock.nowUtc);
      final audit = AuditLogService(restored, nowUtc: _clock.nowUtc);
      if (!(await audit.verifyChain()).isValid) {
        failure = 'audit_chain';
      } else {
        await audit.append(
          actorId: actor.id,
          actorRole: actor.role,
          actionCode: 'backup_restored',
          entityType: 'backup',
          entityId: p.basename(backupPath),
          metadata: <String, Object?>{
            'file_name': p.basename(backupPath),
            'sha256': backupDigest,
            'safety_copy': hadLive ? p.basename(safetyPath) : null,
          },
        );
      }
    } on DbFailure catch (e) {
      failure = e.detailCode ?? e.code.name;
    } on SqliteException catch (e) {
      failure = 'sqlite_${e.extendedResultCode}';
    } on FileSystemException catch (e) {
      failure = 'file_system_${e.osError?.errorCode ?? 'unknown'}';
    } finally {
      await restored?.close();
    }

    if (failure == null) return const Ok(null);

    // Roll back: put the safety copy back exactly.
    await _deleteIfExistsQuietly(tmpPath);
    await _deleteSidecars(liveDbPath);
    if (hadLive) {
      await File(safetyPath).copy(liveDbPath);
      if (File('$safetyPath-wal').existsSync()) {
        await File('$safetyPath-wal').copy('$liveDbPath-wal');
      }
    } else {
      await _deleteIfExistsQuietly(liveDbPath);
    }
    return Err(
      BackupFailure(code: BackupFailureCode.restoreFailed, detailCode: failure),
    );
  }

  /// Copies [source] into [dir] via a `.tmp` file, checks hash and
  /// integrity, then renames. Returns the final path or a failure detail.
  static Future<Result<String, String>> _copyVerified(
    String source,
    String dir,
    String expectedSha256,
  ) async {
    final name = p.basename(source);
    final target = p.join(dir, name);
    final tmp = '$target.tmp';
    try {
      await Directory(dir).create(recursive: true);
      if (File(target).existsSync()) return const Err('name_exists');
      await File(source).copy(tmp);
      final digest = sha256.convert(await File(tmp).readAsBytes()).toString();
      if (digest != expectedSha256) {
        await _deleteIfExists(tmp);
        return const Err('hash_mismatch');
      }
      if (DbIntegrityChecker.checkFile(tmp) case Err()) {
        await _deleteIfExists(tmp);
        return const Err('integrity');
      }
      await File(tmp).rename(target);
      return Ok(target);
    } on FileSystemException catch (e) {
      await _deleteIfExistsQuietly(tmp);
      return Err('file_system_${e.osError?.errorCode ?? 'unknown'}');
    }
  }

  static Future<({List<String> deleted, int failedCount})> _prune(
    String dir,
  ) async {
    final names = Directory(
      dir,
    ).listSync().whereType<File>().map((f) => p.basename(f.path)).toList();
    final deleted = <String>[];
    var failed = 0;
    for (final name in selectForPruning(names)) {
      try {
        await File(p.join(dir, name)).delete();
        deleted.add(name);
      } on FileSystemException {
        // Counted and audit-logged; a locked old file must not fail the
        // new backup.
        failed++;
      }
    }
    return (deleted: deleted, failedCount: failed);
  }

  Future<Err<BackupResult, AppFailure>> _failed(
    BackupFailureCode code,
    String detail,
    String reasonCode,
    Actor actor,
  ) async {
    var auditDetail = detail;
    try {
      await _audit.append(
        actorId: actor.id,
        actorRole: actor.role,
        actionCode: 'backup_failed',
        entityType: 'backup',
        entityId: reasonCode,
        metadata: <String, Object?>{
          'reason_code': reasonCode,
          'failure_code': code.name,
          'detail_code': detail,
        },
      );
    } on DbFailure catch (e) {
      auditDetail = '${detail}_audit_${e.detailCode}';
    } on SqliteException catch (e) {
      auditDetail = '${detail}_audit_sqlite_${e.extendedResultCode}';
    }
    return Err(BackupFailure(code: code, detailCode: auditDetail));
  }

  static int? _readUserVersion(String path) {
    final raw = sqlite3.open(path, mode: OpenMode.readOnly);
    try {
      return raw.select('PRAGMA user_version;').single.values.single as int?;
    } finally {
      raw.close();
    }
  }

  static Future<void> _deleteSidecars(String dbPath) async {
    for (final suffix in ['-wal', '-shm', '-journal']) {
      await _deleteIfExists('$dbPath$suffix');
    }
  }

  static Future<void> _deleteIfExists(String path) async {
    final f = File(path);
    if (f.existsSync()) await f.delete();
  }

  /// Cleanup on an error path: a second error must not hide the first.
  static Future<void> _deleteIfExistsQuietly(String path) async {
    try {
      await _deleteIfExists(path);
    } on FileSystemException {
      return; // The original failure is what gets reported.
    }
  }
}
