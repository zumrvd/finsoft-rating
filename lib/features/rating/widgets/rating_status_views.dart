import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/failure_l10n.dart';
import '../../../application/ports/parser_profile.dart';
import '../../../l10n/app_localizations.dart';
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
