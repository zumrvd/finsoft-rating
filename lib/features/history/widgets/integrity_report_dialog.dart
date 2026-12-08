import 'package:flutter/material.dart';

import '../../../application/ports/integrity_probe.dart';
import '../../../application/use_cases/verify_integrity.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_dialog.dart';

/// Shows what "Bütövlüyü yoxla" found: one line per check (green tick or
/// red cross), every failed run by date and version, and the exported
/// working copies as information only.
Future<void> showIntegrityReport(BuildContext context, IntegrityReport report) {
  final l10n = AppLocalizations.of(context);
  return showAppDialog<void>(
    context: context,
    title: report.passed
        ? l10n.integrityTitlePassed
        : l10n.integrityTitleFailed,
    body: l10n.integrityBody,
    barrierDismissible: true,
    content: IntegrityReportView(report: report),
    actionsBuilder: (dialog) => [
      AppButton(
        key: const ValueKey('integrity-close'),
        label: l10n.actionClose,
        autofocus: true,
        onPressed: () => Navigator.of(dialog).pop(),
      ),
    ],
  );
}

/// The lines of an [IntegrityReport].
final class IntegrityReportView extends StatelessWidget {
  /// Creates an [IntegrityReportView].
  const IntegrityReportView({required this.report, super.key});

  /// The report shown.
  final IntegrityReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final chain = report.auditChain;
    final runsFailure = report.runsFailure;
    final failed = report.failedRuns;
    final notes = report.exportNotes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.s4,
      children: [
        _line(report.databaseProblem == null, switch (report.databaseProblem) {
          null => l10n.integrityDatabaseOk,
          final code => l10n.integrityDatabaseBad(code),
        }),
        _line(report.triggersProblem == null, switch (report.triggersProblem) {
          null => l10n.integrityTriggersOk,
          final code => l10n.integrityTriggersBad(code),
        }),
        _line(chain.isValid, switch (chain) {
          AuditChainStatus(errorCode: final code?) =>
            l10n.integrityAuditUnreadable(code),
          AuditChainStatus(brokenAtSeq: final seq?) =>
            l10n.integrityAuditBroken(seq),
          _ when !chain.tailAnchorMatched => l10n.integrityAuditTail,
          _ => l10n.integrityAuditOk(chain.totalEntries),
        }),
        if (runsFailure != null)
          _line(false, l10n.integrityRunsUnreadable)
        else
          _line(
            failed.isEmpty,
            failed.isEmpty
                ? l10n.integrityArchivesOk(report.runs.length)
                : l10n.integrityArchivesBad(failed.length, report.runs.length),
          ),
        for (final r in failed)
          Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.s16 + AppSpacing.s8,
            ),
            child: Text(
              l10n.integrityRunLine(
                r.run.runDate.toIsoString(),
                r.run.versionNo,
                _archive(l10n, r.source),
                _archive(l10n, r.output),
              ),
              key: ValueKey('integrity-run-${r.run.id}'),
              style: AppText.dialogBody.copyWith(color: AppColors.errText),
            ),
          ),
        if (notes.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s8),
          Text(l10n.integrityExportTitle, style: AppText.reviewBold12),
          for (final r in notes)
            Text(
              l10n.integrityExportLine(
                r.run.runDate.toIsoString(),
                r.run.versionNo,
                _export(l10n, r.exportCopy),
              ),
              style: AppText.dialogBody,
            ),
        ],
        if (report.auditRecordFailure != null) ...[
          const SizedBox(height: AppSpacing.s8),
          Text(
            l10n.integrityNotLogged,
            style: AppText.reviewBold12.copyWith(color: AppColors.errText),
          ),
        ],
      ],
    );
  }

  static Widget _line(bool ok, String text) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.s8,
    children: [
      Icon(
        ok ? AppIcons.check : AppIcons.xcircle,
        size: AppSizes.icon,
        color: ok ? AppColors.okText : AppColors.errText,
      ),
      Expanded(child: Text(text, style: AppText.dialogBody)),
    ],
  );

  static String _archive(AppLocalizations l10n, ArchiveState s) => switch (s) {
    ArchiveState.ok => l10n.integrityStateOk,
    ArchiveState.missing => l10n.integrityStateMissing,
    ArchiveState.changed => l10n.integrityStateChanged,
    ArchiveState.unreadable => l10n.integrityStateUnreadable,
    ArchiveState.notRecorded => l10n.integrityStateNotRecorded,
  };

  static String _export(AppLocalizations l10n, ExportCopyState s) =>
      switch (s) {
        ExportCopyState.same => l10n.integrityStateOk,
        ExportCopyState.changed => l10n.integrityStateChanged,
        ExportCopyState.missing => l10n.integrityStateMissing,
        ExportCopyState.unreadable => l10n.integrityStateUnreadable,
      };
}
