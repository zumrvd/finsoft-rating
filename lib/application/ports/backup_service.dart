import 'package:rating_core/rating_core.dart';

import 'actor.dart';
import 'app_failure.dart';

/// Machine-readable failure codes for backup and restore operations.
enum BackupFailureCode {
  /// An input (folder, path, reason code) is empty or malformed.
  invalidInput,

  /// Writing the snapshot failed, or the new snapshot failed verification
  /// (it was deleted).
  backupFailed,

  /// The primary backup is fine, but the copy to the secondary folder failed
  /// or did not verify.
  secondaryCopyFailed,

  /// The file is missing, corrupt, or fails a schema, trigger or audit check.
  backupInvalid,

  /// The restored database failed verification; the pre-restore safety copy
  /// was put back.
  restoreFailed,

  /// Restore failed and putting the safety copy back failed too. The live
  /// file may be unusable; the safety copy (named in `detailCode`) is kept
  /// next to it for manual recovery.
  restoreFailedSafetyCopyKept,
}

/// Typed failure returned by [BackupService] operations.
final class BackupFailure extends AppFailure {
  /// Creates a [BackupFailure] with a typed [code].
  const BackupFailure({required this.code, super.detailCode, super.cause});

  /// Machine-readable backup failure category.
  final BackupFailureCode code;

  @override
  String toString() =>
      'BackupFailure(code: ${code.name}, detailCode: $detailCode)';
}

/// One backup file in a backup folder.
final class BackupInfo {
  /// Creates a [BackupInfo].
  const BackupInfo({
    required this.fileName,
    required this.createdAt,
    required this.sizeBytes,
    required this.isVerified,
  });

  /// File name (`finsoft_rating_YYYYMMDD_HHMMSS_mmm.db`).
  final String fileName;

  /// UTC time encoded in the file name.
  final DateTime createdAt;

  /// File size in bytes.
  final int sizeBytes;

  /// Whether the file passed full verification when listed.
  final bool isVerified;
}

/// Result of a successful [BackupService.createBackup].
final class BackupResult {
  /// Creates a [BackupResult].
  const BackupResult({
    required this.backupPath,
    required this.sha256,
    required this.sizeBytes,
    required this.prunedFileNames,
    this.secondaryPath,
  });

  /// Full path of the verified primary backup.
  final String backupPath;

  /// Lowercase hex SHA-256 of the backup file.
  final String sha256;

  /// Backup size in bytes.
  final int sizeBytes;

  /// Path of the verified secondary copy, when one was configured.
  final String? secondaryPath;

  /// Backup file names removed by retention pruning (primary folder).
  final List<String> prunedFileNames;
}

/// Port for verified database backups and restores. Backups are plain SQLite
/// files (A-002).
abstract interface class BackupService {
  /// Writes a transactional snapshot, verifies it, optionally copies it to
  /// [secondaryBackupDir], prunes old backups, and audit-logs the outcome.
  /// A failure never touches finalized runs; it returns a typed failure and
  /// writes `backup_failed`.
  Future<Result<BackupResult, AppFailure>> createBackup({
    required String backupDir,
    String? secondaryBackupDir,
    required String reasonCode,
    required Actor actor,
  });

  /// Lists backup files in [backupDir], newest first.
  Future<Result<List<BackupInfo>, AppFailure>> listBackups(String backupDir);

  /// Fully verifies a backup file without changing it.
  Future<Result<void, AppFailure>> verifyBackupFile(String backupPath);

  /// Verifies [backupPath] first, then closes the live database, keeps a
  /// pre-restore safety copy, replaces [liveDbPath], and verifies the
  /// result; on any failure the safety copy is put back.
  Future<Result<void, AppFailure>> restoreBackup({
    required String backupPath,
    required String liveDbPath,
    required Future<void> Function() closeLiveDb,
    required Actor actor,
  });
}
