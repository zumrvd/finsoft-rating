import 'package:path/path.dart' as p;
import 'package:rating_core/rating_core.dart';

import '../../application/ports/app_failure.dart';
import '../../application/ports/file_store.dart';
import '../isolates/killable_isolate.dart';
import 'excel_gate_failure.dart';
import 'xlsx_container_inspector.dart';

export 'xlsx_container_inspector.dart'
    show ExcelGateConfig, XlsxInspection, XlsxInspector, inspectXlsxContainer;

/// A spreadsheet that passed the gate, staged in the private temp folder.
/// The caller deletes [tempCopyPath] when done (`FileStore.deleteTempFile`).
final class StagedSpreadsheet {
  /// Creates a [StagedSpreadsheet].
  const StagedSpreadsheet({
    required this.tempCopyPath,
    required this.sha256,
    required this.byteSize,
    required this.entryCount,
  });

  /// Private copy that every later step reads (never the user's file).
  final String tempCopyPath;

  /// Lowercase hex SHA-256 of the copy (stored as the run's source hash).
  final String sha256;

  /// Size of the copy in bytes.
  final int byteSize;

  /// Number of zip entries.
  final int entryCount;
}

/// Intake gate for untrusted `.xlsx` files (D-033): extension check, copy-
/// first with SHA-256, then [inspectXlsxContainer] on the copy in a worker
/// isolate that is killed on timeout. Any refusal deletes the staged copy.
final class ExcelFileGate {
  /// Creates an [ExcelFileGate]; [inspector] is replaceable for tests.
  ExcelFileGate(this._files, {XlsxInspector inspector = inspectXlsxContainer})
    // A named parameter cannot be private, so no initializing formal here.
    // ignore: prefer_initializing_formals
    : _inspector = inspector;

  final FileStore _files;
  final XlsxInspector _inspector;

  /// Stages [sourcePath] into [tempRootDir] and validates the copy.
  Future<Result<StagedSpreadsheet, AppFailure>> stageAndValidate(
    String sourcePath, {
    required String tempRootDir,
    ExcelGateConfig config = const ExcelGateConfig(),
  }) async {
    if (p.extension(sourcePath).toLowerCase() != '.xlsx') {
      return _refuse(ExcelGateFailureCode.extensionNotXlsx, 'extension');
    }

    // The copy stops past maxFileBytes, so a huge file is never fully read.
    final staged = await _files.stageCopyToPrivateTemp(
      sourcePath,
      tempRootDir: tempRootDir,
      maxBytes: config.maxFileBytes,
    );
    final StagedFile copy;
    switch (staged) {
      case Ok(:final value):
        copy = value;
      case Err(:final error):
        final tooLarge =
            error is FileStoreFailure &&
            error.code == FileStoreFailureCode.tooLarge;
        return tooLarge
            ? _refuse(ExcelGateFailureCode.fileTooLarge, 'max_file_bytes')
            : Err(
                ExcelGateFailure(
                  code: ExcelGateFailureCode.stagingFailed,
                  detailCode: error.detailCode,
                  cause: error,
                ),
              );
    }

    final outcome = await runInKillableIsolate(
      _job(_inspector, copy.tempPath, config),
      timeout: config.timeout,
    );
    final failure = switch (outcome) {
      Ok(value: XlsxInspection(:final code?, :final detailCode)) =>
        ExcelGateFailure(code: code, detailCode: detailCode),
      Ok() => null,
      Err(:final error) => ExcelGateFailure(
        code: error.code == IsolateRunFailureCode.timeout
            ? ExcelGateFailureCode.inspectionTimeout
            : ExcelGateFailureCode.inspectionFailed,
        detailCode: error.detailCode,
        cause: error,
      ),
    };
    if (failure != null) {
      await _files.deleteTempFile(copy.tempPath);
      return Err(failure);
    }
    final inspection = (outcome as Ok<XlsxInspection, IsolateRunFailure>).value;
    return Ok(
      StagedSpreadsheet(
        tempCopyPath: copy.tempPath,
        sha256: copy.sha256,
        byteSize: copy.byteSize,
        entryCount: inspection.entryCount,
      ),
    );
  }

  /// Builds the worker closure from sendable values only (not `this`).
  static XlsxInspection Function() _job(
    XlsxInspector inspector,
    String path,
    ExcelGateConfig config,
  ) =>
      () => inspector(path, config);

  static Err<StagedSpreadsheet, AppFailure> _refuse(
    ExcelGateFailureCode code,
    String detail,
  ) => Err(ExcelGateFailure(code: code, detailCode: detail));
}
