import '../../application/ports/app_failure.dart';

/// Why an untrusted spreadsheet was refused by the intake gate.
enum ExcelGateFailureCode {
  /// The file name does not end in `.xlsx` (`.xlsm`, `.xls`, `.csv`, ...).
  extensionNotXlsx,

  /// The file has zero bytes.
  fileEmpty,

  /// The file is larger than `maxFileBytes`.
  fileTooLarge,

  /// OLE compound file: a legacy `.xls` or a password-protected workbook
  /// (or a zip with encrypted entries).
  passwordProtectedOrLegacy,

  /// Not a zip, a damaged zip, unsafe entry names, or required parts missing.
  corruptOrInvalidXlsx,

  /// Too many entries, too much uncompressed data, a compression ratio above
  /// the limit, or an entry that inflates past its declared size.
  zipBombOrOversized,

  /// A macro project or macro-enabled content type is present.
  macroNotAllowed,

  /// External workbook links are present.
  externalLinksNotAllowed,

  /// The inspection did not finish in time; the worker was killed.
  inspectionTimeout,

  /// The inspection worker failed unexpectedly (fail closed).
  inspectionFailed,

  /// The file could not be copied into the private temp folder.
  stagingFailed,
}

/// Typed failure returned by the Excel intake gate.
final class ExcelGateFailure extends AppFailure {
  /// Creates an [ExcelGateFailure] with a typed [code].
  const ExcelGateFailure({required this.code, super.detailCode, super.cause});

  /// Machine-readable gate failure category.
  final ExcelGateFailureCode code;

  @override
  String toString() =>
      'ExcelGateFailure(code: ${code.name}, detailCode: $detailCode)';
}
