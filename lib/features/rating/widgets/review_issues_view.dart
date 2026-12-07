import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rating_core/rating_core.dart';

import '../../../app/failure_l10n.dart';
import '../../../app/issue_l10n.dart';
import '../../../app/providers.dart';
import '../../../application/ports/app_failure.dart';
import '../../../application/use_cases/import_day.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_toast.dart';
import '../rating_controller.dart';
import '../rating_state.dart';
import 'review_dialogs.dart';

/// The first part of "Sürətli yoxlama" while the day is not ready: every
/// open blocking and needs-confirmation issue with its place in the file
/// and the decisions the core allows. Blocking issues have no override:
/// only excluding the row, adding a status to a list, or fixing the file.
final class ReviewIssuesView extends ConsumerWidget {
  /// Creates a [ReviewIssuesView].
  const ReviewIssuesView({required this.state, super.key});

  /// The checked day.
  final RatingChecked state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final open = state.checked.ranking.issues.where((i) => !i.isResolved);
    final blocking = [
      for (final i in open)
        if (i.severity == IssueSeverity.blocking) i,
    ];
    final confirm = [
      for (final i in open)
        if (i.severity == IssueSeverity.needsConfirmation) i,
    ];
    return ListView(
      children: [
        Text(l10n.issuesIntro, style: AppText.reviewToolbar),
        const SizedBox(height: AppSpacing.s12),
        if (blocking.isNotEmpty) ...[
          Text(
            l10n.issuesBlockingHeading(blocking.length),
            style: AppText.sectionTitle,
          ),
          const SizedBox(height: AppSpacing.s8),
          for (final issue in blocking) IssueCard(issue: issue),
        ],
        if (confirm.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s8),
          Text(
            l10n.issuesConfirmHeading(confirm.length),
            style: AppText.sectionTitle,
          ),
          const SizedBox(height: AppSpacing.s8),
          for (final issue in confirm) IssueCard(issue: issue),
        ],
      ],
    );
  }
}

/// One issue: icon, title, severity, place, details and its actions. Each
/// action asks "Əminsiniz?" first (A-028).
final class IssueCard extends ConsumerWidget {
  /// Creates an [IssueCard].
  const IssueCard({required this.issue, super.key});

  /// The open issue.
  final ValidationIssue issue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final money = ref.watch(moneyFormatterProvider);
    final controller = ref.read(ratingControllerProvider.notifier);
    final blocking = issue.severity == IssueSeverity.blocking;
    final (bg, fg, icon, label) = blocking
        ? (
            AppColors.errRow,
            AppColors.errText,
            AppIcons.xcircle,
            l10n.severityBlocking,
          )
        : (
            AppColors.warnRow,
            AppColors.warnText,
            AppIcons.warn,
            l10n.severityNeedsConfirmation,
          );
    final title = issueTitle(l10n, issue.code);
    final location = issueLocation(l10n, issue);
    final status = issue.params['status'] ?? '';
    final count = int.tryParse(issue.params['count'] ?? '') ?? 0;

    Future<void> decide(
      String body,
      Future<AppFailure?> Function() action,
    ) async {
      if (!await askSure(context, body)) return;
      final failure = await action();
      if (failure != null) {
        ref
            .read(toastProvider.notifier)
            .show(failureMessage(ref.read(appLocalizationsProvider), failure));
      }
    }

    final actions = <Widget>[
      if (issue.code == ValidationIssueCode.unknownStatus &&
          status.isNotEmpty) ...[
        AppButton(
          label: l10n.issueActionAddApproved,
          variant: AppButtonVariant.outlined,
          onPressed: () => decide(
            l10n.sureAddApprovedBody(status, count),
            () => controller.addStatus(status, approved: true),
          ),
        ),
        AppButton(
          label: l10n.issueActionAddExcluded,
          variant: AppButtonVariant.outlined,
          onPressed: () => decide(
            l10n.sureAddExcludedBody(status, count),
            () => controller.addStatus(status, approved: false),
          ),
        ),
      ],
      if (isConfirmable(issue))
        AppButton(
          label: l10n.issueActionConfirm,
          variant: AppButtonVariant.outlined,
          onPressed: () => decide(
            l10n.sureConfirmBody(title),
            () => controller.confirmIssue(issue.id),
          ),
        ),
      if (isExcludable(issue))
        AppButton(
          label: l10n.issueActionExclude,
          variant: AppButtonVariant.outlined,
          onPressed: () => decide(
            l10n.sureExcludeBody(issue.rowIndex!),
            () => controller.excludeRow(issue.id),
          ),
        ),
    ];
    final hint = actions.isNotEmpty
        ? null
        : issue.code == ValidationIssueCode.negativeEmployeeTotal
        ? l10n.issueExcludeHint
        : l10n.issueFixFile;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s8),
      child: Container(
        key: ValueKey('issue-${issue.id}'),
        padding: const EdgeInsets.all(AppSpacing.s12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.s4,
          children: [
            Row(
              spacing: AppSpacing.s8,
              children: [
                Icon(icon, size: AppSizes.icon, color: fg),
                Expanded(
                  child: Text(
                    title,
                    style: AppText.button.copyWith(color: AppColors.gridText),
                  ),
                ),
                Text(label, style: AppText.chip.copyWith(color: fg)),
              ],
            ),
            if (location != null) Text(location, style: AppText.muted12),
            for (final line in issueDetails(l10n, money, issue))
              Text(line, style: AppText.gridCell),
            if (hint != null)
              Text(hint, style: AppText.reviewBold12.copyWith(color: fg)),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.s4),
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: actions,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
