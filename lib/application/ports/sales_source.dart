import 'package:rating_core/rating_core.dart';

import 'app_failure.dart';
import 'parser_profile.dart';

/// One sales file read into core input, plus where it came from.
final class SalesReading {
  /// Creates a [SalesReading].
  const SalesReading({
    required this.day,
    required this.stagedPath,
    required this.sha256,
    required this.byteSize,
    required this.sheetName,
    required this.headerRow,
    required this.columnLetters,
  });

  /// Rows, structural flags and source hash, ready for `buildRanking`.
  final DayInput day;

  /// Private staged copy that was read (archived at export, S25). The caller
  /// deletes it when the run is abandoned (`FileStore.deleteTempFile`).
  final String stagedPath;

  /// Lowercase hex SHA-256 of the staged copy (also `day.sourceSha256`).
  final String sha256;

  /// Size of the staged copy in bytes.
  final int byteSize;

  /// Worksheet that was read.
  final String sheetName;

  /// 1-based row of the detected header.
  final int headerRow;

  /// Column letter of every matched column (an absent key means not found).
  final Map<SalesColumn, String> columnLetters;
}

/// Reads one day's sales export strictly by a [ParserProfile].
abstract interface class SalesSource {
  /// Copies [sourcePath] into [tempRootDir], checks it, and reads it.
  ///
  /// Fails with the gate's failure, an [UnrecognizedLayoutFailure] (found vs
  /// expected headers, never a guess) or a [SalesSourceFailure]. On any
  /// failure the staged copy is deleted.
  Future<Result<SalesReading, AppFailure>> readDay({
    required String sourcePath,
    required ParserProfile profile,
    LocalDate? selectedDate,
    required String tempRootDir,
  });
}

/// Machine-readable reasons a structurally valid container cannot be read.
enum SalesSourceFailureCode {
  /// A workbook part is missing, malformed, or uses a forbidden construct
  /// (for example a DOCTYPE).
  corruptWorkbook,

  /// More rows after the header than the profile's `maxDataRows`.
  tooManyRows,

  /// Reading took longer than the timeout; the worker was killed.
  readTimeout,

  /// The reader failed unexpectedly (fail closed).
  readFailed,
}

/// Typed failure of [SalesSource.readDay] after the gate passed.
final class SalesSourceFailure extends AppFailure {
  /// Creates a [SalesSourceFailure].
  const SalesSourceFailure({required this.code, super.detailCode, super.cause});

  /// Failure category.
  final SalesSourceFailureCode code;

  @override
  String toString() =>
      'SalesSourceFailure(code: ${code.name}, detailCode: $detailCode)';
}

/// Why a layout was not recognized ("Format tanınmadı").
enum LayoutProblem {
  /// The profile names a sheet the workbook does not have.
  sheetNotFound,

  /// No profile sheet name and every sheet is hidden.
  noVisibleSheet,

  /// No row in the header search area holds every required column.
  requiredColumnsNotFound,

  /// A column alias matches more than one header cell.
  ambiguousColumn,
}

/// The layout does not match the profile. Carries what was found so the UI
/// can show found vs expected headers and offer column mapping (S22).
///
/// Holds header text from the file: show it, never log it.
final class UnrecognizedLayoutFailure extends AppFailure {
  /// Creates an [UnrecognizedLayoutFailure].
  const UnrecognizedLayoutFailure({
    required this.problem,
    required this.sheetName,
    required this.sheetNames,
    required this.foundHeadersByRow,
    required this.expectedColumns,
    this.missingColumns = const <SalesColumn>{},
    this.ambiguousColumns = const <SalesColumn, List<String>>{},
    this.headerRow,
  }) : super(detailCode: null);

  /// What went wrong.
  final LayoutProblem problem;

  /// Sheet that was searched (`null` when no sheet was chosen).
  final String? sheetName;

  /// Every sheet of the workbook, in workbook order.
  final List<String> sheetNames;

  /// Searched rows (1-based) -> column letter -> cleaned cell text.
  final Map<int, Map<String, String>> foundHeadersByRow;

  /// Configured aliases of every column.
  final Map<SalesColumn, List<String>> expectedColumns;

  /// Required columns missing from the best candidate row.
  final Set<SalesColumn> missingColumns;

  /// Columns whose aliases match several header cells -> their letters.
  final Map<SalesColumn, List<String>> ambiguousColumns;

  /// Header row in which the ambiguity was found.
  final int? headerRow;

  @override
  String toString() =>
      'UnrecognizedLayoutFailure(problem: ${problem.name}, '
      'missing: ${missingColumns.map((c) => c.name).toList()}, '
      'ambiguous: ${ambiguousColumns.keys.map((c) => c.name).toList()})';
}
