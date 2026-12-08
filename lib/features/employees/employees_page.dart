import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rating_core/rating_core.dart';

import '../../app/failure_l10n.dart';
import '../../app/providers.dart';
import '../../application/ports/app_failure.dart';
import '../../application/roster/roster_listing.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_pill.dart';
import '../../widgets/read_only_grid.dart';

/// The roster as the İşçilər page shows it (active only, Azerbaijani
/// order). Read again whenever the page is built anew.
final rosterListingProvider =
    FutureProvider.autoDispose<Result<RosterListing, AppFailure>>((ref) async {
      final result = await ref
          .watch(rosterRepositoryProvider)
          .listEmployees(includeInactive: false);
      return switch (result) {
        Ok(:final value) => Ok(RosterListing.of(value)),
        Err(:final error) => Err(error),
      };
    });

/// The İşçilər page (DESIGN §12, A-019): a read-only list. The roster
/// comes from another source, so there is no add, edit or deactivate
/// control here. A search field narrows the list by name.
final class EmployeesPage extends ConsumerStatefulWidget {
  /// Creates the [EmployeesPage].
  const EmployeesPage({super.key});

  /// The search field.
  static const Key searchKey = ValueKey('employees-search');

  /// The "{n} aktiv" count.
  static const Key countKey = ValueKey('employees-count');

  @override
  ConsumerState<EmployeesPage> createState() => _EmployeesPageState();
}

final class _EmployeesPageState extends ConsumerState<EmployeesPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return switch (ref.watch(rosterListingProvider)) {
      AsyncData(value: Ok(:final value)) => _list(l10n, value),
      AsyncData(value: Err(:final error)) => Text(
        failureMessage(l10n, error),
        style: AppText.reviewBold12.copyWith(color: AppColors.errText),
      ),
      AsyncError(:final error) => Text(
        '${l10n.failureUnknown} ${l10n.errorCode(error.runtimeType.toString())}',
        style: AppText.reviewBold12.copyWith(color: AppColors.errText),
      ),
      _ => Text(l10n.employeesLoading, style: AppText.muted12),
    };
  }

  Widget _list(AppLocalizations l10n, RosterListing listing) {
    final rows = listing.search(_query);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s12,
      children: [
        Row(
          spacing: AppSpacing.s12,
          children: [
            SizedBox(
              width: AppSizes.employeesSearchWidth,
              height: AppSizes.employeesSearchHeight,
              child: TextField(
                key: EmployeesPage.searchKey,
                style: AppText.gridCell,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: l10n.employeesSearchHint,
                  hintStyle: AppText.muted12,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s8,
                  ),
                  prefixIcon: const Icon(
                    AppIcons.search,
                    size: AppSizes.icon,
                    color: AppColors.muted,
                  ),
                  border: _border,
                  enabledBorder: _border,
                  focusedBorder: _border,
                ),
              ),
            ),
            Text(
              l10n.employeesActiveCount(listing.activeCount),
              key: EmployeesPage.countKey,
              style: AppText.muted12,
            ),
          ],
        ),
        Container(
          padding: AppSizes.employeesInfoPadding,
          decoration: BoxDecoration(
            color: AppColors.chipBlue,
            borderRadius: BorderRadius.circular(AppRadii.header),
          ),
          child: Row(
            spacing: AppSpacing.s8,
            children: [
              const Icon(
                AppIcons.warn,
                size: AppSizes.icon,
                color: AppColors.primary,
              ),
              Expanded(
                child: Text(l10n.employeesInfo, style: AppText.infoLine),
              ),
            ],
          ),
        ),
        ReadOnlyGrid(
          // A new search starts with no row selected.
          key: ValueKey('employees-grid-$_query'),
          columns: [
            GridColumn(
              label: l10n.employeesColNumber,
              width: AppSizes.employeesNumberWidth,
            ),
            GridColumn(label: l10n.employeesColName, bold: true),
            GridColumn(
              label: l10n.employeesColStatus,
              width: AppSizes.employeesStatusWidth,
            ),
          ],
          rows: [
            for (final r in rows)
              [r.number.toString(), r.name, l10n.employeesStatusActive],
          ],
          // Every listed employee is active (inactive ones are not shown).
          cellBuilder: (row, column) => column == 2
              ? AppPill(
                  label: l10n.employeesStatusActive,
                  variant: AppPillVariant.ok,
                )
              : null,
          emptyText: listing.rows.isEmpty
              ? l10n.employeesEmpty
              : l10n.gridNoResults,
        ),
      ],
    );
  }

  static const OutlineInputBorder _border = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(AppRadii.button)),
    borderSide: BorderSide(color: AppColors.inputBorder),
  );
}
