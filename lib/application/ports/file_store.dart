import 'package:rating_core/rating_core.dart';

import 'app_failure.dart';

/// Machine-readable failure codes for [FileStore] operations.
enum FileStoreFailureCode {
  /// A path or file name argument is empty or unsafe.
  invalidInput,

  /// The source file does not exist or cannot be opened.
  sourceMissing,

  /// The source is larger than the allowed maximum; nothing was kept.
  tooLarge,

  /// Copying, renaming or writing failed; nothing was kept.
  copyFailed,

  /// The copy's SHA-256 differs from the source's; the copy was deleted.
  hashMismatch,

  /// Reading a file to hash it failed.
  readFailed,
}

/// Typed failure returned by [FileStore] operations.
final class FileStoreFailure extends AppFailure {
  /// Creates a [FileStoreFailure] with a typed [code].
  const FileStoreFailure({required this.code, super.detailCode, super.cause});

  /// Machine-readable file store failure category.
  final FileStoreFailureCode code;

  @override
  String toString() =>
      'FileStoreFailure(code: ${code.name}, detailCode: $detailCode)';
}

/// A file copied into app-controlled storage, with the SHA-256 of the copy.
final class StagedFile {
  /// Creates a [StagedFile].
  const StagedFile({
    required this.tempPath,
    required this.sha256,
    required this.byteSize,
  });

  /// Path of the copy (private temp folder or archive folder).
  final String tempPath;

  /// Lowercase hex SHA-256 of the copied bytes.
  final String sha256;

  /// Size of the copy in bytes.
  final int byteSize;
}

/// Copies untrusted files into private storage before anything reads them
/// (copy-first), and keeps immutable archive copies.
abstract interface class FileStore {
  /// Copies [sourcePath] to a new uniquely named file in [tempRootDir]
  /// (staged as `.part`, then renamed) and hashes the copied bytes. With
  /// [maxBytes], the copy stops and fails with `tooLarge` once it grows
  /// past that size. Nothing is left behind on failure.
  Future<Result<StagedFile, AppFailure>> stageCopyToPrivateTemp(
    String sourcePath, {
    required String tempRootDir,
    int? maxBytes,
  });

  /// Copies [sourcePath] into [archiveDir] as [targetFileName], verifying
  /// that the copy's SHA-256 equals the source's. Never overwrites: an
  /// existing name gets `_v2`, `_v3`, ... before the extension.
  Future<Result<StagedFile, AppFailure>> archiveFileImmutable(
    String sourcePath,
    String archiveDir,
    String targetFileName,
  );

  /// Lowercase hex SHA-256 of the bytes now in [path] (read in chunks).
  /// A missing file fails `sourceMissing`; any other read error
  /// `readFailed`.
  Future<Result<String, AppFailure>> sha256OfFile(String path);

  /// Best-effort delete of a staged file; a missing file is not an error.
  Future<void> deleteTempFile(String tempPath);

  /// Deletes staged files in [tempRootDir] older than [maxAge] (startup
  /// sweep after a crash). Returns how many were deleted; errors are
  /// counted as not deleted, never thrown.
  Future<int> removeStaleStagedFiles(
    String tempRootDir, {
    Duration maxAge = const Duration(hours: 24),
  });

  /// Renames the `.xlsx` at [path] to [newBaseName]`.xlsx` in the same
  /// folder, never over another file (`_2`, `_3`… while taken), and returns
  /// the new path. A missing file fails `sourceMissing`.
  Future<Result<String, AppFailure>> renameNoOverwrite(
    String path,
    String newBaseName,
  );

  /// Deletes leftover export temp files (`*.xlsx.tmp`) in [dir] (startup
  /// sweep after a crash). Returns how many were deleted; errors are
  /// counted as not deleted, never thrown.
  Future<int> removeLeftoverExportTemps(String dir);
}
