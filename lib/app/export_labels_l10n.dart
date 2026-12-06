import '../application/ports/result_exporter.dart';
import '../l10n/app_localizations.dart';

/// Builds the workbook labels from the ARB strings (D-035, D-036), so the
/// export never carries text that is not in `app_az.arb`.
ExportLabels exportLabelsFrom(AppLocalizations l10n) => ExportLabels(
  ratingSheetName: l10n.exportRatingSheetName,
  checkSheetName: l10n.exportCheckSheetName,
  title: l10n.exportTitle,
  dateLabel: l10n.exportDateLabel,
  colRank: l10n.exportColRank,
  colEmployee: l10n.exportColEmployee,
  colSalesCount: l10n.exportColSalesCount,
  colAmount: l10n.exportColAmount,
  totalLabel: l10n.exportTotalLabel,
  checkMetricHeader: l10n.exportCheckMetricHeader,
  checkValueHeader: l10n.exportCheckValueHeader,
  checkRunDate: l10n.exportCheckRunDate,
  checkRunVersion: l10n.exportCheckRunVersion,
  checkRowsRead: l10n.exportCheckRowsRead,
  checkApproved: l10n.exportCheckApproved,
  checkExcludedStatus: l10n.exportCheckExcludedStatus,
  checkExcludedDate: l10n.exportCheckExcludedDate,
  checkExcludedUser: l10n.exportCheckExcludedUser,
  checkBlank: l10n.exportCheckBlank,
  checkRejected: l10n.exportCheckRejected,
  checkTotalRows: l10n.exportCheckTotalRows,
  checkGrandTotal: l10n.exportCheckGrandTotal,
  checkUserExcludedAmount: l10n.exportCheckUserExcludedAmount,
  checkSourceSha256: l10n.exportCheckSourceSha256,
  checkStatusBreakdown: l10n.exportCheckStatusBreakdown,
  checkNotes: l10n.exportCheckNotes,
  fileNamePrefix: l10n.exportFileNamePrefix,
);
