import 'package:rating_core/rating_core.dart';

import 'app_failure.dart';

/// Every text the exported workbook shows (D-035). S20 uses
/// [ExportLabels.azerbaijaniDefaults]; from S21 the values come from
/// `app_az.arb`. The exporter writes no other text of its own.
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
  });

  /// Azerbaijani labels for M3 (replaced by ARB values in S21).
  const ExportLabels.azerbaijaniDefaults()
    : ratingSheetName = 'Reytinq',
      checkSheetName = 'Yoxlama',
      title = 'Günlük satış reytinqi',
      dateLabel = 'Tarix',
      colRank = 'Yer',
      colEmployee = 'Əməkdaş',
      colSalesCount = 'Satış sayı',
      colAmount = 'Məbləğ',
      totalLabel = 'Cəmi',
      checkMetricHeader = 'Göstərici',
      checkValueHeader = 'Dəyər',
      checkRunDate = 'Tarix',
      checkRunVersion = 'Versiya',
      checkRowsRead = 'Oxunan sətirlər',
      checkApproved = 'Təsdiqlənmiş sətirlər',
      checkExcludedStatus = 'Statusa görə çıxarılan sətirlər',
      checkExcludedDate = 'Tarixə görə çıxarılan sətirlər',
      checkExcludedUser = 'İstifadəçinin çıxardığı sətirlər',
      checkBlank = 'Boş sətirlər',
      checkRejected = 'Rədd edilən sətirlər',
      checkTotalRows = 'Cəmi sətirləri',
      checkGrandTotal = 'Ümumi məbləğ',
      checkUserExcludedAmount = 'İstifadəçinin çıxardığı məbləğ',
      checkSourceSha256 = 'Mənbə faylın SHA-256 kodu',
      checkStatusBreakdown = 'Statusa görə bölgü',
      checkNotes = 'Təsdiq qeydləri';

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
    this.labels = const ExportLabels.azerbaijaniDefaults(),
    this.includeCheckSheet = true,
    this.notes = const <ExportNote>[],
  });

  /// The exportable ranking (`canExport` must be true).
  final RankingResult ranking;

  /// Run version (`1` for the first export of a date, A-004).
  final int versionNo;

  /// Lowercase hex SHA-256 of the source file.
  final String sourceSha256;

  /// Existing folder to write into.
  final String outputDir;

  /// Workbook texts.
  final ExportLabels labels;

  /// Whether to add the control sheet.
  final bool includeCheckSheet;

  /// Confirmed decisions for the control sheet.
  final List<ExportNote> notes;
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

  /// Final file name (`Reytinq_YYYY-MM-DD[_vN][_k].xlsx`).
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

  /// A label is blank, or a sheet name is invalid or repeated.
  invalidLabels,

  /// The output folder does not exist.
  outputDirMissing,

  /// The temp file could not be written.
  writeFailed,

  /// The written file did not read back exactly (fail closed; nothing kept).
  roundTripMismatch,

  /// The verified temp file could not be renamed to its final name.
  renameFailed,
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
abstract interface class ResultExporter {
  /// Exports [request]; on any failure no final file is left behind.
  Future<Result<ExportResult, AppFailure>> export(ExportRequest request);
}
