import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rating_core/rating_core.dart';

import '../../../app/providers.dart';
import '../../../app/failure_l10n.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_pill.dart';
import '../rating_controller.dart';
import '../rating_state.dart';

/// The result stage (DESIGN.md Step 8) on the real engine: the output name
/// (renamable), the ranking summary, the approval status, the way into the
/// review with its open issue counts, and the file actions: open in Excel
/// (read-only), edit in Excel before approval (A-024), and the share menu
/// once the file is approved.
final class ResultView extends ConsumerStatefulWidget {
  /// Creates a [ResultView].
  const ResultView({required this.state, super.key});

  /// Key of the pill with the open blocking count.
  static const Key blockingPillKey = ValueKey('result-blocking-pill');

  /// Key of the pill with the open needs-confirmation count.
  static const Key warnPillKey = ValueKey('result-warn-pill');

  /// Key of the allowed red rows pill.
  static const Key allowedPillKey = ValueKey('result-allowed-pill');

  /// The label above the file name.
  static const Key fileLabelKey = ValueKey('result-file-label');

  /// The draft file write failure.
  static const Key writeFailureKey = ValueKey('result-write-failure');

  /// The approval status pill.
  static const Key statusPillKey = ValueKey('result-status-pill');

  /// The post-run backup warning.
  static const Key backupWarningKey = ValueKey('result-backup-warning');

  /// The "v2 — Düzəliş" pill of a confirmed corrected version.
  static const Key correctionPillKey = ValueKey('result-correction-pill');

  /// The warning that a final rating already exists for the day.
  static const Key existingFinalKey = ValueKey('result-existing-final');

  /// "Excel-də aç (yalnız oxu)".
  static const Key openExcelKey = ValueKey('result-open-excel');

  /// "Excel-də redaktə et".
  static const Key editExcelKey = ValueKey('result-edit-excel');

  /// "Paylaş" (locked before approval).
  static const Key shareKey = ValueKey('result-share');

  /// The share menu under the buttons.
  static const Key shareMenuKey = ValueKey('result-share-menu');

  /// The current state.
  final RatingChecked state;

  @override
  ConsumerState<ResultView> createState() => _ResultViewState();
}

final class _ResultViewState extends ConsumerState<ResultView> {
  bool _shareOpen = false;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final l10n = AppLocalizations.of(context);
    final money = ref.watch(moneyFormatterProvider);
    final controller = ref.read(ratingControllerProvider.notifier);
    final ranking = state.checked.ranking;
    final review = state.review;
    int open(IssueSeverity s) =>
        ranking.issues.where((i) => i.severity == s && !i.isResolved).length;
    // Before the day is ready the counts are the open issues; then they are
    // the review's unresolved red and orange rows.
    final redCount = review?.unresolvedRedCount ?? open(IssueSeverity.blocking);
    final warnCount =
        review?.unresolvedWarnCount ?? open(IssueSeverity.needsConfirmation);
    final finished = review?.finished ?? false;
    final output = state.output;
    final approved = output.done != null;
    final hasFile = output.file != null && !output.writing;
    final canEdit =
        hasFile &&
        !approved &&
        !output.approving &&
        !state.checked.needsCorrection;
    final allowed = review?.allowedRed.length ?? 0;
    // Sum of the totals shown in the final file (edits included).
    final total =
        review?.shownTotal ??
        ranking.rankedRows.fold<Money>(
          Money.zero,
          (sum, row) => sum + row.total,
        );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.resultMaxWidth),
        child: Container(
          padding: const EdgeInsets.all(AppSizes.resultPadding),
          decoration: BoxDecoration(
            color: AppColors.white,
            border: Border.all(color: AppColors.cardBorder),
            borderRadius: BorderRadius.circular(AppRadii.card),
          ),
          child: Column(
            spacing: AppSizes.resultGap,
            children: [
              Container(
                width: AppSizes.resultTile,
                height: AppSizes.resultTile,
                decoration: BoxDecoration(
                  color: AppColors.chipBlue,
                  borderRadius: BorderRadius.circular(
                    AppSizes.resultTileRadius,
                  ),
                ),
                child: const Icon(
                  AppIcons.file,
                  size: AppSizes.resultTileIcon,
                  color: AppColors.primary,
                ),
              ),
              Text(
                output.file != null
                    ? l10n.resultFileReady
                    : output.writing
                    ? l10n.resultFileWriting
                    : l10n.resultFileLabel,
                key: ResultView.fileLabelKey,
                style: AppText.muted12,
              ),
              _FileNameRow(
                name: output.file?.baseName ?? state.outputBaseName,
                onRename: approved || output.writing || output.approving
                    ? null
                    : controller.renameOutput,
              ),
              if (output.writeFailure case final failure?) ...[
                Text(
                  l10n.resultFileWriteFailed(failureMessage(l10n, failure)),
                  key: ResultView.writeFailureKey,
                  style: AppText.reviewBold12.copyWith(
                    color: AppColors.errText,
                  ),
                  textAlign: TextAlign.center,
                ),
                AppButton(
                  label: l10n.resultRetryWrite,
                  variant: AppButtonVariant.outlined,
                  onPressed: controller.retryDraftFile,
                ),
              ],
              Text(
                ranking.reconciliation == null
                    ? l10n.resultNotComputed
                    : l10n.resultSummary(
                        ranking.rankedRows.length,
                        money.format(total),
                      ),
                style: AppText.muted12,
                textAlign: TextAlign.center,
              ),
              if (state.checked.latestFinal case final last?
                  when state.checked.needsCorrection)
                Text(
                  l10n.ratingExistingFinal(
                    last.runDate.toIsoString(),
                    last.versionNo,
                  ),
                  key: ResultView.existingFinalKey,
                  style: AppText.reviewBold12.copyWith(
                    color: AppColors.errText,
                  ),
                  textAlign: TextAlign.center,
                ),
              if (state.checked.correctionConfirmed)
                AppPill(
                  key: ResultView.correctionPillKey,
                  label: l10n.resultCorrectionPill(
                    state.checked.nextVersion ?? 0,
                  ),
                  variant: AppPillVariant.blue,
                ),
              if (approved)
                AppPill(
                  key: ResultView.statusPillKey,
                  label: l10n.statusApproved,
                  variant: AppPillVariant.ok,
                  icon: AppIcons.check,
                )
              else
                AppPill(
                  key: ResultView.statusPillKey,
                  label: l10n.statusNotApproved,
                  variant: AppPillVariant.warn,
                  icon: AppIcons.warn,
                ),
              if (output.done?.backupFailure != null)
                Text(
                  l10n.resultBackupWarning,
                  key: ResultView.backupWarningKey,
                  style: AppText.reviewBold12.copyWith(
                    color: AppColors.errText,
                  ),
                  textAlign: TextAlign.center,
                ),
              if (allowed > 0)
                Container(
                  key: ResultView.allowedPillKey,
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.errText),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: AppPill(
                    label: l10n.resultAllowedPill(allowed),
                    variant: AppPillVariant.err,
                    icon: AppIcons.xcircle,
                  ),
                ),
              if (finished)
                AppButton(
                  label: l10n.resultViewReview,
                  variant: AppButtonVariant.outlined,
                  large: true,
                  onPressed: () => controller.setReviewOpen(true),
                )
              else
                _ReviewButton(
                  label: l10n.reviewTitle,
                  blocking: l10n.resultBlockingCount(redCount),
                  warn: l10n.resultWarnCount(warnCount),
                  onPressed: state.checked.needsCorrection
                      ? null
                      : () => controller.setReviewOpen(true),
                ),
              AppButton(
                key: ResultView.openExcelKey,
                label: l10n.resultOpenExcel,
                icon: AppIcons.open,
                variant: AppButtonVariant.outlined,
                large: true,
                onPressed: hasFile
                    ? () => controller.openInExcel(edit: false)
                    : null,
              ),
              AppButton(
                key: ResultView.editExcelKey,
                label: l10n.resultEditExcel,
                icon: canEdit ? AppIcons.pen : AppIcons.lock,
                variant: AppButtonVariant.outlined,
                large: true,
                onPressed: canEdit
                    ? () => controller.openInExcel(edit: true)
                    : null,
              ),
              if (approved)
                AppButton(
                  key: ResultView.shareKey,
                  label: l10n.resultShare,
                  icon: AppIcons.open,
                  variant: AppButtonVariant.outlined,
                  large: true,
                  onPressed: () => setState(() => _shareOpen = !_shareOpen),
                )
              else
                AppButton(
                  key: ResultView.shareKey,
                  label: l10n.resultShareLocked,
                  icon: AppIcons.lock,
                  variant: AppButtonVariant.outlined,
                  large: true,
                  onPressed: null,
                ),
              if (approved && _shareOpen)
                _ShareMenu(
                  onPick: (item) {
                    setState(() => _shareOpen = false);
                    controller.share(item);
                  },
                ),
              AppButton(
                label: l10n.ratingNewFile,
                variant: AppButtonVariant.outlined,
                large: true,
                onPressed: controller.reset,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The "Paylaş" menu (DESIGN §9): white, 1 px border, radius 6, the menu
/// shadow, three text buttons.
final class _ShareMenu extends StatelessWidget {
  const _ShareMenu({required this.onPick});

  final ValueChanged<ShareItem> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget item(ShareItem value, String label) => TextButton(
      key: ValueKey('share-${value.name}'),
      onPressed: () => onPick(value),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.s8,
          horizontal: AppSizes.menuItemPadH,
        ),
        alignment: Alignment.centerLeft,
      ),
      child: Text(label, style: AppText.menuItem),
    );
    return Container(
      key: ResultView.shareMenuKey,
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s4),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.gridLine),
        borderRadius: BorderRadius.circular(AppRadii.header),
        boxShadow: AppShadows.menu,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          item(ShareItem.reveal, l10n.shareReveal),
          item(ShareItem.copyFile, l10n.shareCopyFile),
          item(ShareItem.email, l10n.shareEmail),
        ],
      ),
    );
  }
}

/// "{name}.xlsx" with a pen; while renaming, a 230 × 30 field, ".xlsx" and
/// a check. Enter or the check saves.
final class _FileNameRow extends StatefulWidget {
  const _FileNameRow({required this.name, required this.onRename});

  final String name;

  /// `null` while the name cannot change (approved, being written).
  final ValueChanged<String>? onRename;

  @override
  State<_FileNameRow> createState() => _FileNameRowState();
}

final class _FileNameRowState extends State<_FileNameRow> {
  final TextEditingController _text = TextEditingController();
  bool _editing = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _start() => setState(() {
    _text.text = widget.name;
    _editing = true;
  });

  void _save() {
    widget.onRename?.call(_text.text);
    setState(() => _editing = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_editing) ...[
          SizedBox(
            width: AppSizes.renameFieldWidth,
            height: AppSizes.renameFieldHeight,
            child: TextField(
              key: const ValueKey('result-rename-field'),
              controller: _text,
              autofocus: true,
              style: AppText.body,
              onSubmitted: (_) => _save(),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.s8,
                  vertical: AppSpacing.s4,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(
                    Radius.circular(AppRadii.button),
                  ),
                  borderSide: BorderSide(color: AppColors.inputBorder),
                ),
              ),
            ),
          ),
          Text(l10n.resultExtension, style: AppText.fileName),
        ] else
          Flexible(
            child: Text(
              l10n.resultFileName(widget.name),
              style: AppText.fileName,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        if (widget.onRename != null || _editing)
          SizedBox.square(
            dimension: AppSizes.renameButton,
            child: IconButton(
              padding: EdgeInsets.zero,
              iconSize: AppSizes.icon,
              color: AppColors.muted,
              tooltip: _editing ? l10n.resultRenameSave : l10n.resultRename,
              icon: Icon(_editing ? AppIcons.check : AppIcons.pen),
              onPressed: _editing ? _save : _start,
            ),
          ),
      ],
    );
  }
}

/// The large primary "Sürətli yoxlama" button with two white count pills.
final class _ReviewButton extends StatelessWidget {
  const _ReviewButton({
    required this.label,
    required this.blocking,
    required this.warn,
    required this.onPressed,
  });

  final String label;
  final String blocking;
  final String warn;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    // Montserrat has no ✕ or ⚠ glyph, so the marks are icons.
    Widget pill(Key key, IconData icon, String text, Color color) => Container(
      key: key,
      height: AppSizes.pillHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.pillPadH),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSizes.pillGap,
        children: [
          Icon(icon, size: AppSizes.pillIcon, color: color),
          Text(text, style: AppText.chip.copyWith(color: color)),
        ],
      ),
    );
    return SizedBox(
      width: double.infinity,
      height: AppSizes.buttonLargeHeight,
      child: TextButton(
        onPressed: onPressed,
        style: ButtonStyle(
          backgroundColor: const WidgetStatePropertyAll(AppColors.primary),
          overlayColor: const WidgetStatePropertyAll(AppColors.none),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.button),
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSizes.buttonIconGap,
          children: [
            Text(label, style: AppText.button.copyWith(color: AppColors.white)),
            pill(
              ResultView.blockingPillKey,
              AppIcons.xcircle,
              blocking,
              AppColors.errText,
            ),
            pill(
              ResultView.warnPillKey,
              AppIcons.warn,
              warn,
              AppColors.warnText,
            ),
          ],
        ),
      ),
    );
  }
}
