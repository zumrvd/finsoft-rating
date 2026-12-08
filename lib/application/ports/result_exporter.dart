import 'package:rating_core/rating_core.dart';

import 'app_failure.dart';

/// Every text the exported workbook shows, including its file name prefix
/// (D-035, A-004). The values come only from `app_az.arb` (S21, D-036):
/// the presentation layer builds this object, and the exporter writes no
/// text of its own.
final class ExportLabels {
  /// Creates [ExportLabels].
  const ExportLabels({
    required this.ratingSheetName,
    required this.checkSheetName,
    required this.title,
    required this.dateLabel,
    required this.colRank,
    required this.colEmployee,
    required this.colSalesCount,
    required this.colAmount,
    required this.totalLabel,
    required this.checkMetricHeader,
    required this.checkValueHeader,
    required this.checkRunDate,
    required this.checkRunVersion,
    required this.checkRowsRead,
    required this.checkApproved,
    required this.checkExcludedStatus,
    required this.checkExcludedDate,
    required this.checkExcludedUser,
    required this.checkBlank,
    required this.checkRejected,
    required this.checkTotalRows,
    required this.checkGrandTotal,
    required this.checkUserExcludedAmount,
    required this.checkSourceSha256,
    required this.checkStatusBreakdown,
    required this.checkNotes,
    required this.fileNamePrefix,
  });

  /// Ranking sheet name.
  final String ratingSheetName;

  /// Control sheet name.
  final String checkSheetName;

  /// Ranking sheet title (row 1).
  final String title;

  /// Label before the run date (row 1).
  final String dateLabel;

  /// Rank column header.
  final String colRank;

  /// Employee column header.
  final String colEmployee;

  /// Approved sales count column header.
  final String colSalesCount;

  /// Amount column header.
  final String colAmount;

  /// Total row label.
  final String totalLabel;

  /// Control sheet: first column header.
  final String checkMetricHeader;

  /// Control sheet: second column header.
  final String checkValueHeader;

  /// Control sheet: run date.
  final String checkRunDate;

  /// Control sheet: run version.
  final String checkRunVersion;

  /// Control sheet: rows read.
  final String checkRowsRead;

  /// Control sheet: approved rows.
  final String checkApproved;

  /// Control sheet: rows excluded by status.
  final String checkExcludedStatus;

  /// Control sheet: rows excluded by date.
  final String checkExcludedDate;

  /// Control sheet: rows the user excluded.
  final String checkExcludedUser;

  /// Control sheet: blank rows.
  final String checkBlank;

  /// Control sheet: rejected rows.
  final String checkRejected;

  /// Control sheet: total/subtotal rows.
  final String checkTotalRows;

  /// Control sheet: grand total.
  final String checkGrandTotal;

  /// Control sheet: amount the user excluded.
  final String checkUserExcludedAmount;

  /// Control sheet: source file SHA-256.
  final String checkSourceSha256;

  /// Control sheet: status breakdown heading.
  final String checkStatusBreakdown;

  /// Control sheet: confirmation notes heading.
  final String checkNotes;

  /// Result file name prefix (A-004: `<prefix>_YYYY-MM-DD[_vN].xlsx`).
  final String fileNamePrefix;

  /// Every label, for validation.
  List<String> get all => [
    ratingSheetName,
    checkSheetName,
    title,
    dateLabel,
    colRank,
    colEmployee,
    colSalesCount,
    colAmount,
    totalLabel,
    checkMetricHeader,
    checkValueHeader,
    checkRunDate,
    checkRunVersion,
    checkRowsRead,
    checkApproved,
    checkExcludedStatus,
    checkExcludedDate,
    checkExcludedUser,
    checkBlank,
    checkRejected,
    checkTotalRows,
    checkGrandTotal,
    checkUserExcludedAmount,
    checkSourceSha256,
    checkStatusBreakdown,
    checkNotes,
    fileNamePrefix,
  ];
}

/// One confirmed decision shown on the control sheet: an already localized
/// [title] (what was confirmed) and the user's [reason].
final class ExportNote {
  /// Creates an [ExportNote].
  const ExportNote({required this.title, required this.reason});

  /// Localized description of the confirmed issue.
  final String title;

  /// The reason the user recorded.
  final String reason;
}

/// Everything needed to export one run.
final class ExportRequest {
  /// Creates an [ExportRequest].
  const ExportRequest({
    required this.ranking,
    required this.versionNo,
    required this.sourceSha256,
    required this.outputDir,
    required this.labels,
    this.includeCheckSheet = true,
    this.notes = const <ExportNote>[],
    this.baseName,
    this.amountOverrides = const <String, Money>{},
  });

  /// The exportable ranking (`canExport` must be true).
  final RankingResult ranking;

  /// Run version (`1` for the first export of a date, A-004).
  final int versionNo;

  /// Lowercase hex SHA-256 of the source file.
  final String sourceSha256;

  /// Existing folder to write into.
  final String outputDir;

  /// Workbook texts, from `app_az.arb`.
  final ExportLabels labels;

  /// Whether to add the control sheet.
  final bool includeCheckSheet;

  /// Confirmed decisions for the control sheet.
  final List<ExportNote> notes;

  /// File name without `.xlsx` chosen by the user (A-025); `null` keeps
  /// the A-004 name. `_2`, `_3`… are still appended while it is taken.
  final String? baseName;

  /// Amounts the final file shows instead of the computed total, by
  /// employee ID: only allowed red rows (A-023). Ranks, counts and the
  /// control sheet keep the computed figures; the ranking sheet's total
  /// row is the sum of the shown amounts.
  final Map<String, Money> amountOverrides;
}

/// A verified, finished export.
final class ExportResult {
  /// Creates an [ExportResult].
  const ExportResult({
    required this.path,
    required this.fileName,
    required this.sha256,
    required this.byteSize,
  });

  /// Final file path.
  final String path;

  /// Final file name (`<prefix>_YYYY-MM-DD[_vN][_k].xlsx`, A-004).
  final String fileName;

  /// Lowercase hex SHA-256 of the final file.
  final String sha256;

  /// Size in bytes.
  final int byteSize;
}

/// Machine-readable export failure categories.
enum ExportFailureCode {
  /// The ranking cannot be exported (`canExport` false, no run date, or its
  /// totals disagree).
  notExportable,

  /// Version, hash or folder argument is malformed.
  invalidInput,

  /// A label is blank, a sheet name is invalid or repeated, or the file
  /// name prefix is not a safe file name part.
  invalidLabels,

  /// The output folder does not exist.
  outputDirMissing,

  /// The temp file could not be written.
  writeFailed,

  /// The written file did not read back exactly (fail closed; nothing kept).
  roundTripMismatch,

  /// The verified temp file could not be renamed to its final name.
  renameFailed,

  /// A file on disk does not match the workbook it should hold.
  fileMismatch,
}

/// Typed failure of [ResultExporter.export].
final class ExportFailure extends AppFailure {
  /// Creates an [ExportFailure].
  const ExportFailure({required this.code, super.detailCode, super.cause});

  /// Failure category.
  final ExportFailureCode code;

  @override
  String toString() =>
      'ExportFailure(code: ${code.name}, detailCode: $detailCode)';
}

/// Writes a ranking to a verified result file that never overwrites another.
/// Why a draft file edited in Excel could not be read back (A-024).
enum EditedFileProblem {
  /// The file fails a safety check or cannot be parsed.
  unreadable,

  /// The reading did not finish in time.
  timeout,

  /// The ranking sheet is missing or was renamed.
  sheetMissing,

  /// A ranking row holds a name that is not one of the day's employees
  /// (rows added, deleted or renamed).
  nameChanged,

  /// A name appears twice.
  nameRepeated,

  /// An amount cell is empty or holds text.
  amountNotNumber,

  /// An amount is negative.
  amountNegative,

  /// An amount has more than 2 decimals or is out of range.
  amountInvalid,
}

/// Typed failure of [ResultExporter.readShownTotals].
final class EditedFileFailure extends AppFailure {
  /// Creates an [EditedFileFailure].
  const EditedFileFailure({
    required this.problem,
    this.cell,
    super.detailCode,
    super.cause,
  });

  /// What is wrong.
  final EditedFileProblem problem;

  /// The cell it is about (for example `D7`), if any.
  final String? cell;

  @override
  String toString() =>
      'EditedFileFailure(problem: ${problem.name}, cell: $cell, '
      'detailCode: $detailCode)';
}

abstract interface class ResultExporter {
  /// Exports [request]; on any failure no final file is left behind.
  Future<Result<ExportResult, AppFailure>> export(ExportRequest request);

  /// Reads the file at [path] back and checks it holds exactly the
  /// workbook [request] describes (the read-back of the export, run again
  /// before approval). A mismatch fails with `fileMismatch`.
  Future<Result<void, AppFailure>> verifyFile(
    ExportRequest request,
    String path,
  );

  /// Reads the amounts of a draft file the user edited in Excel (A-024):
  /// every ranked employee of [request] with the amount the file now
  /// shows, keyed by employee ID. Anything else in the file is ignored.
  /// Fails with [EditedFileFailure] (fail closed).
  Future<Result<Map<String, Money>, AppFailure>> readShownTotals(
    ExportRequest request,
    String path,
  );
}
