import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rating_core/rating_core.dart';

import '../../../app/failure_l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../application/ports/parser_profile.dart';
import '../../../l10n/app_localizations.dart';
import '../rating_controller.dart';
import '../rating_state.dart';
import 'column_mapping_dialog.dart';

/// `checking`: progress while the file is copied, checked and read.
final class CheckingView extends StatelessWidget {
  /// Creates a [CheckingView].
  const CheckingView({required this.state, super.key});

  /// The current state.
  final RatingChecking state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.ratingChecking,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            const LinearProgressIndicator(),
            const SizedBox(height: 16),
            Text(l10n.ratingCheckingDetail(state.fileName)),
          ],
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
    final scheme = Theme.of(context).colorScheme;
    return _Panel(
      children: [
        Row(
          children: [
            Icon(Icons.block, color: scheme.error),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.ratingFailedTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(l10n.ratingFileLabel(state.fileName)),
        const SizedBox(height: 8),
        Text(failureMessage(l10n, state.failure)),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          children: [
            FilledButton(
              onPressed: controller.pickFile,
              child: Text(l10n.ratingChooseAnother),
            ),
            OutlinedButton(
              onPressed: controller.reset,
              child: Text(l10n.ratingNewFile),
            ),
          ],
        ),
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
        Text(
          l10n.ratingDateTitle,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Text(l10n.ratingFileLabel(state.fileName)),
        const SizedBox(height: 8),
        Text(l10n.ratingDatePrompt),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final date in state.pending.dates)
              OutlinedButton(
                onPressed: () => controller.selectDate(date),
                child: Text(date.toIsoString()),
              ),
          ],
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: controller.reset,
          child: Text(l10n.ratingNewFile),
        ),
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
    final theme = Theme.of(context);
    final controller = ref.read(ratingControllerProvider.notifier);
    final layout = state.layout.layout;
    String names(Iterable<SalesColumn> columns) =>
        columns.map((c) => salesColumnLabel(l10n, c)).join(', ');
    final rows = layout.foundHeadersByRow.keys.toList()..sort();
    return _Panel(
      children: [
        Row(
          children: [
            Icon(Icons.help_outline, color: theme.colorScheme.error),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.ratingLayoutTitle,
                style: theme.textTheme.titleLarge,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(l10n.ratingFileLabel(state.fileName)),
        if (layout.sheetName case final sheet?)
          Text(l10n.ratingLayoutSheet(sheet)),
        const SizedBox(height: 8),
        Text(l10n.ratingLayoutBody),
        if (layout.missingColumns.isNotEmpty)
          Text(l10n.ratingLayoutMissing(names(layout.missingColumns))),
        if (layout.ambiguousColumns.isNotEmpty)
          Text(l10n.ratingLayoutAmbiguous(names(layout.ambiguousColumns.keys))),
        const SizedBox(height: 16),
        Text(l10n.ratingLayoutFoundHeaders, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        for (final row in rows)
          Text(
            '${l10n.ratingLayoutRow(row)}: '
            '${[for (final e in layout.foundHeadersByRow[row]!.entries) '${e.key}: ${e.value}'].join(' | ')}',
          ),
        const SizedBox(height: 16),
        Text(l10n.ratingLayoutExpected, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        for (final column in SalesColumn.values)
          Text(
            '${column.isRequired ? l10n.columnRequiredSuffix(salesColumnLabel(l10n, column)) : l10n.columnOptionalSuffix(salesColumnLabel(l10n, column))}: '
            '${(layout.expectedColumns[column] ?? const <String>[]).isEmpty ? l10n.columnNone : layout.expectedColumns[column]!.join(', ')}',
          ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          children: [
            FilledButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => ColumnMappingDialog(
                  layout: layout,
                  onSave: controller.saveMapping,
                ),
              ),
              child: Text(l10n.ratingMapColumns),
            ),
            OutlinedButton(
              onPressed: controller.pickFile,
              child: Text(l10n.ratingChooseAnother),
            ),
          ],
        ),
      ],
    );
  }
}

/// A checked day: its stage, run date, issue counts and draft; plus the
/// missing-status confirmation when needed. S23–S24 replace the summary
/// with the issues panel and the preview.
final class CheckedView extends ConsumerWidget {
  /// Creates a [CheckedView].
  const CheckedView({required this.state, super.key});

  /// The current state.
  final RatingChecked state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final controller = ref.read(ratingControllerProvider.notifier);
    final checked = state.checked;
    final tokens = theme.extension<SeverityTokens>()!;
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
        DecoratedBox(
          decoration: BoxDecoration(
            color: token.background,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(
                  state is RatingReady
                      ? Icons.check_circle_outline
                      : token.icon,
                  color: token.foreground,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: token.foreground,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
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
            style: TextStyle(color: theme.colorScheme.error),
          ),
        if (checked.pendingMissingStatus != null) ...[
          const SizedBox(height: 16),
          const _MissingStatusCard(),
        ],
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: controller.reset,
          child: Text(l10n.ratingNewFile),
        ),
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(token.icon),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.missingStatusTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(l10n.missingStatusBody),
            const SizedBox(height: 12),
            TextField(
              controller: _reason,
              maxLength: 500,
              decoration: InputDecoration(
                labelText: l10n.reasonLabel,
                errorText: _error,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _busy ? null : _confirm,
              child: Text(l10n.actionConfirm),
            ),
          ],
        ),
      ),
    );
  }
}

/// Common padded, scrollable column for the intake views.
final class _Panel extends StatelessWidget {
  const _Panel({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );
  }
}
