import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rating_core/rating_core.dart';

import '../../../app/failure_l10n.dart';
import '../../../application/ports/parser_profile.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/app_button.dart';
import '../rating_controller.dart';
import '../rating_state.dart';
import 'column_mapping_dialog.dart';

/// `checking`: progress while the file is copied, checked and read (part of
/// the drop stage; the guide's preview needs the rows first).
final class CheckingView extends StatelessWidget {
  /// Creates a [CheckingView].
  const CheckingView({required this.state, super.key});

  /// The current state.
  final RatingChecking state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(top: AppSizes.loadingTopMargin),
        child: SizedBox(
          width: AppSizes.loadingWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.s12,
            children: [
              Text(l10n.ratingChecking, style: AppText.sectionTitle),
              const LinearProgressIndicator(color: AppColors.primary),
              Text(
                l10n.ratingCheckingDetail(state.fileName),
                style: AppText.muted12,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// `failed`: why the file was refused, and a way to pick another.
final class FailedView extends ConsumerWidget {
  /// Creates a [FailedView].
  const FailedView({required this.state, super.key});

  /// The current state.
  final RatingFailed state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(ratingControllerProvider.notifier);
    return _Panel(
      children: [
        _Title(
          icon: AppIcons.xcircle,
          color: AppColors.errText,
          text: l10n.ratingFailedTitle,
        ),
        Text(l10n.ratingFileLabel(state.fileName)),
        Text(failureMessage(l10n, state.failure)),
        _Buttons([
          AppButton(
            label: l10n.ratingChooseAnother,
            onPressed: controller.pickFile,
            autofocus: true,
          ),
          AppButton(
            label: l10n.ratingNewFile,
            variant: AppButtonVariant.outlined,
            onPressed: controller.reset,
          ),
        ]),
      ],
    );
  }
}

/// The date question: one button per exact date found in the file.
final class DateSelectionView extends ConsumerWidget {
  /// Creates a [DateSelectionView].
  const DateSelectionView({required this.state, super.key});

  /// The current state.
  final RatingNeedsDate state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(ratingControllerProvider.notifier);
    return _Panel(
      children: [
        Text(l10n.ratingDateTitle, style: AppText.sectionTitle),
        Text(l10n.ratingFileLabel(state.fileName)),
        Text(l10n.ratingDatePrompt),
        _Buttons([
          for (final date in state.pending.dates)
            AppButton(
              label: date.toIsoString(),
              variant: AppButtonVariant.outlined,
              onPressed: () => controller.selectDate(date),
            ),
        ]),
        _Buttons([
          AppButton(
            label: l10n.ratingNewFile,
            variant: AppButtonVariant.outlined,
            onPressed: controller.reset,
          ),
        ]),
      ],
    );
  }
}

/// "Format tanınmadı": found headers versus expected columns, and the way
/// into the column mapping.
final class LayoutUnrecognizedView extends ConsumerWidget {
  /// Creates a [LayoutUnrecognizedView].
  const LayoutUnrecognizedView({required this.state, super.key});

  /// The current state.
  final RatingLayoutUnrecognized state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(ratingControllerProvider.notifier);
    final layout = state.layout.layout;
    String names(Iterable<SalesColumn> columns) =>
        columns.map((c) => salesColumnLabel(l10n, c)).join(', ');
    final rows = layout.foundHeadersByRow.keys.toList()..sort();
    return _Panel(
      children: [
        _Title(
          icon: AppIcons.warn,
          color: AppColors.warnText,
          text: l10n.ratingLayoutTitle,
        ),
        Text(l10n.ratingFileLabel(state.fileName)),
        if (layout.sheetName case final sheet?)
          Text(l10n.ratingLayoutSheet(sheet)),
        Text(l10n.ratingLayoutBody),
        if (layout.missingColumns.isNotEmpty)
          Text(l10n.ratingLayoutMissing(names(layout.missingColumns))),
        if (layout.ambiguousColumns.isNotEmpty)
          Text(l10n.ratingLayoutAmbiguous(names(layout.ambiguousColumns.keys))),
        Text(l10n.ratingLayoutFoundHeaders, style: AppText.sectionTitle),
        for (final row in rows)
          Text(
            '${l10n.ratingLayoutRow(row)}: '
            '${[for (final e in layout.foundHeadersByRow[row]!.entries) '${e.key}: ${e.value}'].join(' | ')}',
          ),
        Text(l10n.ratingLayoutExpected, style: AppText.sectionTitle),
        for (final column in SalesColumn.values)
          Text(
            '${column.isRequired ? l10n.columnRequiredSuffix(salesColumnLabel(l10n, column)) : l10n.columnOptionalSuffix(salesColumnLabel(l10n, column))}: '
            '${(layout.expectedColumns[column] ?? const <String>[]).isEmpty ? l10n.columnNone : layout.expectedColumns[column]!.join(', ')}',
          ),
        _Buttons([
          AppButton(
            label: l10n.ratingMapColumns,
            onPressed: () => showDialog<void>(
              context: context,
              barrierColor: AppColors.barrier,
              builder: (_) => ColumnMappingDialog(
                layout: layout,
                onSave: controller.saveMapping,
              ),
            ),
          ),
          AppButton(
            label: l10n.ratingChooseAnother,
            variant: AppButtonVariant.outlined,
            onPressed: controller.pickFile,
          ),
        ]),
      ],
    );
  }
}

/// The review screen ("Sürətli yoxlama") until S23 builds the full one:
/// "Geri" back to the result, then the checked day's stage, run date,
/// open issue counts and draft, and the missing-status confirmation.
final class ReviewView extends ConsumerWidget {
  /// Creates a [ReviewView].
  const ReviewView({required this.state, super.key});

  /// The current state.
  final RatingChecked state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(ratingControllerProvider.notifier);
    final checked = state.checked;
    final tokens = Theme.of(context).extension<SeverityTokens>()!;
    final (severity, label) = switch (state) {
      RatingBlocked() => (IssueSeverity.blocking, l10n.stageBlocked),
      RatingNeedsConfirmation() => (
        IssueSeverity.needsConfirmation,
        l10n.stageNeedsConfirmation,
      ),
      RatingReady() => (IssueSeverity.info, l10n.stageReady),
    };
    final token = tokens.of(severity);
    int count(IssueSeverity s) => checked.ranking.issues
        .where((i) => i.severity == s && !i.isResolved)
        .length;
    final runDate = checked.ranking.runDate;
    final latestFinal = checked.latestFinal;
    return _Panel(
      children: [
        SizedBox(
          height: AppSizes.reviewBarHeight,
          child: Row(
            spacing: AppSpacing.s12,
            children: [
              TextButton.icon(
                onPressed: () => controller.setReviewOpen(false),
                icon: const Icon(
                  AppIcons.back,
                  size: AppSizes.iconBack,
                  color: AppColors.primary,
                ),
                label: Text(l10n.reviewBack, style: AppText.reviewBar),
              ),
              Text(
                l10n.reviewHeading(runDate?.toIsoString() ?? ''),
                style: AppText.reviewBar,
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(AppSpacing.s12),
          decoration: BoxDecoration(
            color: token.background,
            borderRadius: BorderRadius.circular(AppRadii.card),
          ),
          child: Row(
            spacing: AppSpacing.s8,
            children: [
              Icon(
                state is RatingReady ? AppIcons.check : token.icon,
                color: token.foreground,
              ),
              Expanded(
                child: Text(
                  label,
                  style: AppText.sectionTitle.copyWith(color: token.foreground),
                ),
              ),
            ],
          ),
        ),
        Text(l10n.ratingFileLabel(state.fileName)),
        Text(
          runDate == null
              ? l10n.ratingNoRunDate
              : l10n.ratingRunDate(runDate.toIsoString()),
        ),
        Text(
          l10n.ratingIssueCounts(
            count(IssueSeverity.blocking),
            count(IssueSeverity.needsConfirmation),
            count(IssueSeverity.info),
          ),
        ),
        if (checked.draft case final draft?)
          Text(l10n.ratingDraftSaved(draft.runDate.toIsoString())),
        if (latestFinal != null)
          Text(
            l10n.ratingExistingFinal(
              latestFinal.runDate.toIsoString(),
              latestFinal.versionNo,
            ),
            style: const TextStyle(color: AppColors.errText),
          ),
        if (checked.pendingMissingStatus != null) const _MissingStatusCard(),
      ],
    );
  }
}

final class _MissingStatusCard extends ConsumerStatefulWidget {
  const _MissingStatusCard();

  @override
  ConsumerState<_MissingStatusCard> createState() => _MissingStatusCardState();
}

final class _MissingStatusCardState extends ConsumerState<_MissingStatusCard> {
  final TextEditingController _reason = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    setState(() => _busy = true);
    final failure = await ref
        .read(ratingControllerProvider.notifier)
        .confirmMissingStatus(_reason.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = failure == null
          ? null
          : failureMessage(AppLocalizations.of(context), failure);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final token = Theme.of(
      context,
    ).extension<SeverityTokens>()!.of(IssueSeverity.needsConfirmation);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: token.background,
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.s8,
        children: [
          _Title(
            icon: token.icon,
            color: token.foreground,
            text: l10n.missingStatusTitle,
          ),
          Text(l10n.missingStatusBody),
          TextField(
            controller: _reason,
            maxLength: 500,
            decoration: InputDecoration(
              labelText: l10n.reasonLabel,
              errorText: _error,
              filled: true,
              fillColor: AppColors.white,
              border: const OutlineInputBorder(),
            ),
          ),
          AppButton(
            label: l10n.actionConfirm,
            onPressed: _busy ? null : _confirm,
          ),
        ],
      ),
    );
  }
}

/// An icon and a bold title on one line.
final class _Title extends StatelessWidget {
  const _Title({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    spacing: AppSpacing.s8,
    children: [
      Icon(icon, color: color),
      Expanded(child: Text(text, style: AppText.sectionTitle)),
    ],
  );
}

/// Buttons in a wrapping row, 8 px apart.
final class _Buttons extends StatelessWidget {
  const _Buttons(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.s8,
    runSpacing: AppSpacing.s8,
    children: children,
  );
}

/// Common readable-width column for the intake and review views.
final class _Panel extends StatelessWidget {
  const _Panel({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.panelMaxWidth),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.s8,
          children: children,
        ),
      ),
    );
  }
}
