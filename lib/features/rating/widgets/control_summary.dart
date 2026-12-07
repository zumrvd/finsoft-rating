import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../application/review/review_session.dart';
import '../../../application/use_cases/import_day.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/tokens.dart';

/// The control summary shown in the `Bitir` dialog (S24, owner answer):
/// the run date and version, the row accounting, the money accounting, the
/// file's own total row, the dual computation and the ranking rules. Each
/// check reads its result from the core reconciliation; nothing is
/// recomputed here.
final class ControlSummary extends ConsumerWidget {
  /// Creates a [ControlSummary].
  const ControlSummary({
    required this.checked,
    required this.session,
    super.key,
  });

  /// Key of the whole summary.
  static const Key summaryKey = ValueKey('control-summary');

  /// The checked day (ready, so its reconciliation exists).
  final ImportChecked checked;

  /// The review, for the shown total when red rows were allowed.
  final ReviewSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final money = ref.watch(moneyFormatterProvider);
    final ranking = checked.ranking;
    final report = ranking.reconciliation!;
    final rows = report.rowAccounting;
    final sums = report.moneyAccounting;
    final statusCounts = ranking.statusExclusionCounts.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final fileTotal = sums.fileReportedTotal;
    final shown = session.shownTotal;
    return Column(
      key: summaryKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.s4,
      children: [
        _Line(
          l10n.summaryDate(
            ranking.runDate!.toIsoString(),
            checked.nextVersion ?? 1,
          ),
          bold: true,
        ),
        _Line(l10n.summaryRowsRead(rows.rowsRead)),
        _Line(l10n.summaryApproved(rows.approvedCount)),
        _Line(l10n.summaryExcludedStatus(rows.excludedStatusCount)),
        for (final e in statusCounts)
          _Line(l10n.summaryStatusLine(e.key, e.value), indent: true),
        _Line(l10n.summaryExcludedDate(rows.excludedDateCount)),
        _Line(l10n.summaryBlank(rows.blankCount)),
        _Line(l10n.summaryUserExcluded(rows.userExcludedCount)),
        _Line(l10n.summaryRejected(rows.rejectedCount)),
        const SizedBox(height: AppSpacing.s4),
        _Check(
          rows.isBalanced,
          rows.isBalanced
              ? l10n.summaryRowsBalanced
              : l10n.summaryRowsUnbalanced,
        ),
        _Check(
          sums.isBalanced,
          sums.isBalanced
              ? l10n.summaryMoney(
                  money.format(sums.approvedInputSum),
                  money.format(sums.rankingTotalSum),
                  money.format(sums.userExcludedSum),
                )
              : l10n.summaryMoneyUnbalanced,
        ),
        switch ((fileTotal, report.fileTotalMatched)) {
          (final total?, true) => _Check(
            true,
            l10n.summaryFileTotalMatched(money.format(total)),
          ),
          (final total?, _) => _Check(
            false,
            l10n.summaryFileTotalMismatch(money.format(total)),
          ),
          (null, _) => _Line(l10n.summaryFileTotalAbsent),
        },
        _Check(
          report.dualPathMatched,
          report.dualPathMatched
              ? l10n.summaryDualPath
              : l10n.summaryDualPathFailed,
        ),
        _Check(
          report.invariantsPassed,
          report.invariantsPassed
              ? l10n.summaryInvariants
              : l10n.summaryInvariantsFailed,
        ),
        if (shown != sums.rankingTotalSum)
          _Check(false, l10n.summaryShownTotal(money.format(shown))),
        const SizedBox(height: AppSpacing.s4),
        _Line(
          l10n.summarySource(checked.context.reading.sha256.substring(0, 12)),
          muted: true,
        ),
      ],
    );
  }
}

final class _Line extends StatelessWidget {
  const _Line(
    this.text, {
    this.bold = false,
    this.indent = false,
    this.muted = false,
  });

  final String text;
  final bool bold;
  final bool indent;
  final bool muted;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(left: indent ? AppSpacing.s16 : 0),
    child: Text(
      text,
      style: muted
          ? AppText.muted12
          : bold
          ? AppText.reviewBold12.copyWith(color: AppColors.gridText)
          : AppText.gridCell,
    ),
  );
}

/// A reconciliation line with a check (passed) or a cross (failed) icon.
final class _Check extends StatelessWidget {
  const _Check(this.passed, this.text);

  final bool passed;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = passed ? AppColors.okText : AppColors.errText;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.s8,
      children: [
        Icon(
          passed ? AppIcons.check : AppIcons.xcircle,
          size: AppSizes.pillIcon,
          color: color,
        ),
        Expanded(
          child: Text(text, style: AppText.gridCell.copyWith(color: color)),
        ),
      ],
    );
  }
}
