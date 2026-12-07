import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_pill.dart';
import '../../../widgets/read_only_grid.dart';
import '../rating_controller.dart';
import '../rating_state.dart';
import 'column_mapping_dialog.dart';

/// The preview stage (DESIGN.md Step 8): "Bu düzgün fayldır?", pills with
/// the file facts, the rows exactly as read, and the two answers. Nothing
/// has been checked or saved yet.
final class PreviewView extends ConsumerWidget {
  /// Creates a [PreviewView].
  const PreviewView({required this.state, super.key});

  /// The current state.
  final RatingPreview state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final money = ref.watch(moneyFormatterProvider);
    final controller = ref.read(ratingControllerProvider.notifier);
    final preview = state.preview;
    final reading = preview.context.reading;
    final rows = preview.dataRows;
    // Found columns in file order (A, B, …, Z, AA, …).
    final byLetter = reading.columnLetters.entries.toList()
      ..sort(
        (x, y) => x.value.length != y.value.length
            ? x.value.length.compareTo(y.value.length)
            : x.value.compareTo(y.value),
      );
    final found = [for (final e in byLetter) salesColumnLabel(l10n, e.key)];
    final hidden = reading.day.structuralFlags.hiddenColumns.length;
    final date = preview.fileDate;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.previewTitle, style: AppText.sectionTitle),
        const SizedBox(height: AppSpacing.s8),
        Wrap(
          spacing: AppSizes.pillGap,
          runSpacing: AppSizes.pillGap,
          children: [
            AppPill(label: state.fileName, icon: AppIcons.file),
            if (date != null)
              AppPill(label: l10n.previewDate(date.toIsoString())),
            AppPill(label: l10n.previewRows(rows.length)),
            AppPill(label: l10n.previewFound(found.join(' · '))),
            if (hidden > 0) AppPill(label: l10n.previewHidden(hidden)),
          ],
        ),
        const SizedBox(height: AppSizes.previewPillsBottom),
        ReadOnlyGrid(
          showFooter: false,
          columns: [
            GridColumn(
              label: l10n.columnDate,
              width: AppSizes.previewDateWidth,
            ),
            GridColumn(label: l10n.columnEmployeeName),
            GridColumn(
              label: l10n.columnAmount,
              width: AppSizes.previewAmountWidth,
              alignEnd: true,
            ),
            GridColumn(
              label: l10n.columnStatus,
              width: AppSizes.previewStatusWidth,
            ),
          ],
          rows: [
            for (final row in rows)
              [
                row.date?.toIsoString() ?? row.rawDateText ?? '',
                row.employeeName ?? '',
                switch (row.amount) {
                  final amount? => money.format(amount),
                  null => row.rawAmountText ?? '',
                },
                row.status ?? '',
              ],
          ],
        ),
        const SizedBox(height: AppSpacing.s12),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          spacing: AppSpacing.s8,
          children: [
            AppButton(
              label: l10n.previewWrongFile,
              variant: AppButtonVariant.outlined,
              onPressed: controller.reset,
            ),
            AppButton(
              label: l10n.previewContinue,
              onPressed: controller.confirmPreview,
              autofocus: true,
            ),
          ],
        ),
      ],
    );
  }
}
