import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rating_core/rating_core.dart';

import '../../app/failure_l10n.dart';
import '../../app/providers.dart';
import '../../application/history/history_listing.dart';
import '../../application/ports/app_failure.dart';
import '../../application/use_cases/verify_integrity.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/tokens.dart';
import '../rating/rating_controller.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/app_pill.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/read_only_grid.dart';
import 'widgets/integrity_report_dialog.dart';

/// Final runs as Tarixçə lists them. Read again whenever the page is built
/// anew, so a run approved on Bugün is there.
final historyListingProvider =
    FutureProvider.autoDispose<Result<HistoryListing, AppFailure>>((ref) async {
      final result = await ref.watch(runRepositoryProvider).listRuns();
      return switch (result) {
        Ok(:final value) => Ok(HistoryListing.of(value)),
        Err(:final error) => Err(error),
      };
    });

/// The Tarixçə page (DESIGN §11): the final runs with what their review
/// found, two checkbox filters, and a filter row (date, status). Nothing
/// here changes a run; the open button shows the archived result file
/// read-only.
final class HistoryPage extends ConsumerStatefulWidget {
  /// Creates the [HistoryPage].
  const HistoryPage({super.key});

  /// "Yalnız fərqi olanlar (⚠ / ✕)".
  static const Key onlyDifferencesKey = ValueKey('history-only-differences');

  /// "Yalnız icazəli qırmızı".
  static const Key onlyAllowedRedKey = ValueKey('history-only-allowed-red');

  /// The Tarix filter input.
  static const Key dateFilterKey = ValueKey('history-date-filter');

  /// The Status filter dropdown.
  static const Key statusFilterKey = ValueKey('history-status-filter');

  /// "Bütövlüyü yoxla".
  static const Key verifyKey = ValueKey('history-verify');

  /// "Düzəliş edilmiş versiya yarat".
  static const Key correctionKey = ValueKey('history-correction');

  /// The open button of the run with [runId].
  static Key openKey(String runId) => ValueKey('history-open-$runId');

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

final class _HistoryPageState extends ConsumerState<HistoryPage> {
  HistoryFilter _filter = const HistoryFilter();
  String? _selectedRunId;
  bool _verifying = false;

  // Kept here so the typed date survives every rebuild of the grid.
  final TextEditingController _date = TextEditingController();

  @override
  void dispose() {
    _date.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return switch (ref.watch(historyListingProvider)) {
      AsyncData(value: Ok(:final value)) => _list(l10n, value),
      AsyncData(value: Err(:final error)) => Text(
        failureMessage(l10n, error),
        style: AppText.reviewBold12.copyWith(color: AppColors.errText),
      ),
      AsyncError(:final error) => Text(
        '${l10n.failureUnknown} ${l10n.errorCode(error.runtimeType.toString())}',
        style: AppText.reviewBold12.copyWith(color: AppColors.errText),
      ),
      _ => Text(l10n.historyLoading, style: AppText.muted12),
    };
  }

  void _set(HistoryFilter Function(HistoryFilter f) change) =>
      setState(() => _filter = change(_filter));

  Widget _list(AppLocalizations l10n, HistoryListing listing) {
    final rows = listing.filter(_filter);
    final selectedIndex = rows.indexWhere((r) => r.run.id == _selectedRunId);
    final selected = selectedIndex < 0 ? null : rows[selectedIndex];
    final canCorrect = selected != null && listing.isLatestOfDate(selected);
    final money = ref.watch(moneyFormatterProvider);
    String count(int? n) => n?.toString() ?? l10n.historyNoCount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s12,
      children: [
        SizedBox(
          height: AppSizes.historyTopRowHeight,
          child: Row(
            spacing: AppSpacing.s16,
            children: [
              _checkbox(
                key: HistoryPage.onlyDifferencesKey,
                label: l10n.historyOnlyDifferences,
                icons: const [AppIcons.warn, AppIcons.xcircle],
                value: _filter.onlyDifferences,
                onChanged: (v) => _set(
                  (f) => HistoryFilter(
                    date: f.date,
                    status: f.status,
                    onlyDifferences: v,
                    onlyAllowedRed: f.onlyAllowedRed,
                  ),
                ),
              ),
              _checkbox(
                key: HistoryPage.onlyAllowedRedKey,
                label: l10n.historyOnlyAllowedRed,
                value: _filter.onlyAllowedRed,
                onChanged: (v) => _set(
                  (f) => HistoryFilter(
                    date: f.date,
                    status: f.status,
                    onlyDifferences: f.onlyDifferences,
                    onlyAllowedRed: v,
                  ),
                ),
              ),
            ],
          ),
        ),
        // S30 actions, on their own line so the guide's checkbox row
        // keeps its layout at the smallest window size.
        Wrap(
          alignment: WrapAlignment.end,
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s8,
          children: [
            AppButton(
              key: HistoryPage.verifyKey,
              label: _verifying ? l10n.historyVerifying : l10n.historyVerify,
              icon: AppIcons.check,
              variant: AppButtonVariant.outlined,
              // Locked while running, so one press runs one check.
              onPressed: _verifying ? null : _verify,
            ),
            Tooltip(
              message: canCorrect ? '' : l10n.historyCorrectionHint,
              child: AppButton(
                key: HistoryPage.correctionKey,
                label: l10n.historyCorrection,
                icon: AppIcons.pen,
                onPressed: canCorrect ? () => _startCorrection(selected) : null,
              ),
            ),
          ],
        ),
        ReadOnlyGrid(
          columns: [
            GridColumn(
              label: l10n.historyColDate,
              width: AppSizes.historyDateWidth,
            ),
            GridColumn(label: l10n.historyColFile),
            GridColumn(
              label: l10n.historyColTotal,
              width: AppSizes.historyTotalWidth,
              alignEnd: true,
            ),
            GridColumn(
              label: l10n.historyColWarn,
              icon: AppIcons.warn,
              width: AppSizes.historyWarnWidth,
              alignEnd: true,
            ),
            GridColumn(
              label: l10n.historyColFixed,
              icon: AppIcons.xcircle,
              width: AppSizes.historyFixedWidth,
              alignEnd: true,
            ),
            GridColumn(
              label: l10n.historyColAllowed,
              icon: AppIcons.xcircle,
              width: AppSizes.historyAllowedWidth,
              alignEnd: true,
            ),
            GridColumn(
              label: l10n.historyColStatus,
              width: AppSizes.historyStatusWidth,
            ),
            GridColumn(
              label: l10n.historyColOpen,
              width: AppSizes.historyOpenWidth,
            ),
          ],
          rows: [
            for (final r in rows)
              [
                r.run.runDate.toIsoString(),
                r.fileName,
                money.formatMinor(r.shownTotalMinor),
                count(r.review?.warnCount),
                count(r.review?.fixedRedCount),
                count(r.review?.allowedRedCount),
                _statusLabel(l10n, r),
                '',
              ],
          ],
          filterCells: [
            _dateFilter(l10n),
            null,
            null,
            null,
            null,
            null,
            _statusFilter(l10n),
            null,
          ],
          selectedRow: selectedIndex < 0 ? null : selectedIndex,
          onRowTap: (index) =>
              setState(() => _selectedRunId = rows[index].run.id),
          cellBuilder: (index, column) => _cell(l10n, rows[index], column),
          emptyText: listing.rows.isEmpty
              ? l10n.historyEmpty
              : l10n.gridNoResults,
        ),
      ],
    );
  }

  Widget? _cell(AppLocalizations l10n, HistoryRow row, int column) {
    switch (column) {
      case 5:
        final allowed = row.review?.allowedRedCount ?? 0;
        return allowed > 0
            ? AppPill(label: allowed.toString(), variant: AppPillVariant.err)
            : null;
      case 6:
        // Scaled down rather than clipped if a label ever outgrows 200 px.
        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: AppPill(
            label: _statusLabel(l10n, row),
            variant: switch (row.status) {
              HistoryStatus.approved => AppPillVariant.ok,
              HistoryStatus.allowedRed => AppPillVariant.err,
              HistoryStatus.correction ||
              HistoryStatus.withNotes => AppPillVariant.warn,
            },
          ),
        );
      case 7:
        return IconButton(
          key: HistoryPage.openKey(row.run.id),
          tooltip: l10n.historyOpen,
          padding: EdgeInsets.zero,
          iconSize: AppSizes.icon,
          color: AppColors.primary,
          icon: const Icon(AppIcons.open),
          onPressed: () => _open(row),
        );
    }
    return null;
  }

  Future<void> _verify() async {
    setState(() => _verifying = true);
    final IntegrityReport report;
    try {
      report = await ref.read(verifyIntegrityProvider).run();
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
    if (!mounted) return;
    await showIntegrityReport(context, report);
  }

  /// Hands the run to Bugün; an open, unapproved file there is closed
  /// only after a yes.
  Future<void> _startCorrection(HistoryRow row) async {
    final rating = ref.read(ratingControllerProvider.notifier);
    final l10n = AppLocalizations.of(context);
    if (rating.hasOpenFile) {
      final yes = await showAppDialog<bool>(
        context: context,
        title: l10n.sureTitle,
        body: l10n.historyCorrectionCloseBody,
        barrierDismissible: true,
        actionsBuilder: (dialog) => [
          AppButton(
            key: const ValueKey('correction-close-cancel'),
            label: l10n.actionCancel,
            variant: AppButtonVariant.outlined,
            autofocus: true,
            onPressed: () => Navigator.of(dialog).pop(false),
          ),
          AppButton(
            key: const ValueKey('correction-close-yes'),
            label: l10n.sureContinue,
            onPressed: () => Navigator.of(dialog).pop(true),
          ),
        ],
      );
      if (yes != true) return;
    }
    final started = await rating.startCorrection(row.run);
    if (!started) {
      ref.read(toastProvider.notifier).show(l10n.historyCorrectionBusy);
    }
  }

  /// Opens the archived result read-only in Excel (the archive copy, so a
  /// moved or edited output file does not matter).
  Future<void> _open(HistoryRow row) async {
    final path = row.run.archiveOutputPath ?? row.run.outputPath;
    if (path == null) return;
    final result = await ref.read(shareActionsProvider).openReadOnly(path);
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    ref.read(toastProvider.notifier).show(switch (result) {
      Ok() => l10n.toastOpenReadOnly,
      Err(:final error) => failureMessage(l10n, error),
    });
  }

  static String _statusLabel(AppLocalizations l10n, HistoryRow row) =>
      switch (row.status) {
        HistoryStatus.approved => l10n.historyStatusApproved,
        HistoryStatus.withNotes => l10n.historyStatusWithNotes,
        HistoryStatus.allowedRed => l10n.historyStatusAllowedRed,
        HistoryStatus.correction => l10n.historyStatusCorrectionVersion(
          row.run.versionNo,
        ),
      };

  Widget _checkbox({
    required Key key,
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
    List<IconData> icons = const [],
  }) => InkWell(
    key: key,
    onTap: () => onChanged(!value),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.s8,
      children: [
        SizedBox.square(
          dimension: AppSizes.historyCheckbox,
          child: Checkbox(
            value: value,
            activeColor: AppColors.primary,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
            onChanged: (v) => onChanged(v ?? false),
          ),
        ),
        Text(label, style: AppText.gridCell),
        // ⚠ / ✕ as icons: Montserrat has neither glyph.
        for (final (i, icon) in icons.indexed)
          Icon(
            icon,
            key: ValueKey('history-check-icon-$i'),
            size: AppSizes.pillIcon,
            color: i == 0 ? AppColors.warnText : AppColors.errText,
          ),
      ],
    ),
  );

  Widget _dateFilter(AppLocalizations l10n) => TextField(
    key: HistoryPage.dateFilterKey,
    controller: _date,
    style: AppText.gridCell,
    onChanged: (v) => _set(
      (f) => HistoryFilter(
        date: v,
        status: f.status,
        onlyDifferences: f.onlyDifferences,
        onlyAllowedRed: f.onlyAllowedRed,
      ),
    ),
    decoration: InputDecoration(
      isDense: true,
      hintText: l10n.historyDateHint,
      hintStyle: AppText.muted12,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
      border: _border,
      enabledBorder: _border,
      focusedBorder: _border,
    ),
  );

  Widget _statusFilter(AppLocalizations l10n) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border.all(color: AppColors.inputBorder),
      borderRadius: BorderRadius.circular(AppRadii.input),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<HistoryStatus?>(
        key: HistoryPage.statusFilterKey,
        value: _filter.status,
        isExpanded: true,
        isDense: true,
        style: AppText.gridCell,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
        items: [
          DropdownMenuItem(value: null, child: Text(l10n.historyStatusAll)),
          for (final s in HistoryStatus.values)
            DropdownMenuItem(
              value: s,
              child: Text(switch (s) {
                HistoryStatus.approved => l10n.historyStatusApproved,
                HistoryStatus.withNotes => l10n.historyStatusWithNotes,
                HistoryStatus.allowedRed => l10n.historyStatusAllowedRed,
                HistoryStatus.correction => l10n.historyStatusCorrection,
              }),
            ),
        ],
        onChanged: (v) => _set(
          (f) => HistoryFilter(
            date: f.date,
            status: v,
            onlyDifferences: f.onlyDifferences,
            onlyAllowedRed: f.onlyAllowedRed,
          ),
        ),
      ),
    ),
  );

  static const OutlineInputBorder _border = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(AppRadii.input)),
    borderSide: BorderSide(color: AppColors.inputBorder),
  );
}
