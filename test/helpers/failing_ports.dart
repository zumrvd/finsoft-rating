import 'package:finsoft_rating/application/ports/actor.dart';
import 'package:finsoft_rating/application/ports/app_failure.dart';
import 'package:finsoft_rating/application/ports/file_store.dart';
import 'package:finsoft_rating/application/ports/result_exporter.dart';
import 'package:finsoft_rating/application/ports/run_repository.dart';
import 'package:rating_core/rating_core.dart';

/// A database failure as the run repository reports it.
const AppFailure dbDown = RunFailure(
  code: RunFailureCode.databaseError,
  detailCode: 'injected',
);

/// Run repository that delegates to [inner] but fails `finalizeRun` the
/// next [failFinalize] times (a database transaction that rolls back).
final class FailingRunRepository implements RunRepository {
  FailingRunRepository(this.inner, {this.failFinalize = 0});

  final RunRepository inner;
  int failFinalize;
  int finalizeCalls = 0;

  @override
  Future<Result<StoredRun, AppFailure>> finalizeRun({
    required String draftRunId,
    required RankingResult ranking,
    required String sourceSha256,
    required int versionNo,
    List<IssueResolution> resolutions = const <IssueResolution>[],
    required String outputSha256,
    required String outputPath,
    required String archiveSourcePath,
    required String archiveOutputPath,
    required Actor actor,
    RunReviewSummary? review,
  }) async {
    finalizeCalls++;
    if (failFinalize > 0) {
      failFinalize--;
      return const Err(dbDown);
    }
    return inner.finalizeRun(
      draftRunId: draftRunId,
      ranking: ranking,
      sourceSha256: sourceSha256,
      versionNo: versionNo,
      resolutions: resolutions,
      outputSha256: outputSha256,
      outputPath: outputPath,
      archiveSourcePath: archiveSourcePath,
      archiveOutputPath: archiveOutputPath,
      actor: actor,
      review: review,
    );
  }

  @override
  Future<Result<StoredRun, AppFailure>> createOrReplaceDraftRun({
    required LocalDate runDate,
    required int versionNo,
    required String sourceSha256,
    required String parserProfileId,
    required List<ValidationIssue> issues,
    List<IssueResolution> resolutions = const <IssueResolution>[],
    int rowsRead = 0,
    int rowsApproved = 0,
    String? correctionReason,
    String? supersedesRunId,
    required Actor actor,
  }) => inner.createOrReplaceDraftRun(
    runDate: runDate,
    versionNo: versionNo,
    sourceSha256: sourceSha256,
    parserProfileId: parserProfileId,
    issues: issues,
    resolutions: resolutions,
    rowsRead: rowsRead,
    rowsApproved: rowsApproved,
    correctionReason: correctionReason,
    supersedesRunId: supersedesRunId,
    actor: actor,
  );

  @override
  Future<Result<int, AppFailure>> getNextVersionForDate(LocalDate date) =>
      inner.getNextVersionForDate(date);

  @override
  Future<Result<List<StoredRun>, AppFailure>> findDraftRuns() =>
      inner.findDraftRuns();

  @override
  Future<Result<StoredRun, AppFailure>> recordDraftOutput({
    required String draftRunId,
    required String outputPath,
    required String outputSha256,
    required Actor actor,
  }) => inner.recordDraftOutput(
    draftRunId: draftRunId,
    outputPath: outputPath,
    outputSha256: outputSha256,
    actor: actor,
  );

  @override
  Future<Result<StoredRun, AppFailure>> markRunQuarantined(
    String draftRunId,
    String reasonCode,
    Actor actor,
  ) => inner.markRunQuarantined(draftRunId, reasonCode, actor);

  @override
  Future<Result<List<StoredRun>, AppFailure>> listRuns() => inner.listRuns();

  @override
  Future<Result<RunDetail, AppFailure>> getRunDetail(String runId) =>
      inner.getRunDetail(runId);
}

/// File store that delegates to [inner] but fails `archiveFileImmutable`
/// the next [failArchive] times (a full or unplugged archive disk).
final class FailingFileStore implements FileStore {
  FailingFileStore(this.inner, {this.failArchive = 0});

  final FileStore inner;
  int failArchive;

  @override
  Future<Result<StagedFile, AppFailure>> archiveFileImmutable(
    String sourcePath,
    String archiveDir,
    String targetFileName,
  ) async {
    if (failArchive > 0) {
      failArchive--;
      return const Err(
        FileStoreFailure(
          code: FileStoreFailureCode.copyFailed,
          detailCode: 'injected',
        ),
      );
    }
    return inner.archiveFileImmutable(sourcePath, archiveDir, targetFileName);
  }

  @override
  Future<Result<StagedFile, AppFailure>> stageCopyToPrivateTemp(
    String sourcePath, {
    required String tempRootDir,
    int? maxBytes,
  }) => inner.stageCopyToPrivateTemp(
    sourcePath,
    tempRootDir: tempRootDir,
    maxBytes: maxBytes,
  );

  @override
  Future<Result<String, AppFailure>> sha256OfFile(String path) =>
      inner.sha256OfFile(path);

  @override
  Future<void> deleteTempFile(String tempPath) =>
      inner.deleteTempFile(tempPath);

  @override
  Future<int> removeStaleStagedFiles(
    String tempRootDir, {
    Duration maxAge = const Duration(hours: 24),
  }) => inner.removeStaleStagedFiles(tempRootDir, maxAge: maxAge);

  @override
  Future<Result<String, AppFailure>> renameNoOverwrite(
    String path,
    String newBaseName,
  ) => inner.renameNoOverwrite(path, newBaseName);

  @override
  Future<int> removeLeftoverExportTemps(String dir) =>
      inner.removeLeftoverExportTemps(dir);
}

/// Exporter that fails with [code] without writing anything (an I/O error
/// before or at the rename, as the real exporter reports it).
final class FailingExporter implements ResultExporter {
  FailingExporter(this.inner, this.code);

  final ResultExporter inner;
  final ExportFailureCode code;

  @override
  Future<Result<ExportResult, AppFailure>> export(
    ExportRequest request,
  ) async => Err(ExportFailure(code: code, detailCode: 'injected'));

  @override
  Future<Result<void, AppFailure>> verifyFile(
    ExportRequest request,
    String path,
  ) => inner.verifyFile(request, path);

  @override
  Future<Result<Map<String, Money>, AppFailure>> readShownTotals(
    ExportRequest request,
    String path,
  ) => inner.readShownTotals(request, path);
}
