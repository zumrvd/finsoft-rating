import 'package:flutter/material.dart';

import '../../../application/use_cases/import_day.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/tokens.dart';
import '../rating_state.dart';

/// How a loading line is drawn.
enum LoadingLineStatus {
  /// Finished: okText with a check.
  done,

  /// Running: primary, bold, with a spinner.
  active,

  /// Not started: muted, with blank space.
  waiting,
}

/// The loading stage (DESIGN.md Step 8): one line per real check step.
final class LoadingView extends StatelessWidget {
  /// Creates a [LoadingView].
  const LoadingView({required this.state, super.key});

  /// The current state.
  final RatingLoading state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String label(ImportCheckStep step) => switch (step) {
      ImportCheckStep.readFile => l10n.loadingReadFile,
      ImportCheckStep.matchNames => l10n.loadingMatchNames,
      ImportCheckStep.checkTotals => l10n.loadingCheckTotals,
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(top: AppSizes.loadingTopMargin),
        child: SizedBox(
          width: AppSizes.loadingWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.s12,
            children: [
              for (final step in ImportCheckStep.values)
                LoadingLine(
                  label: label(step),
                  status: step.index < state.step
                      ? LoadingLineStatus.done
                      : step.index == state.step
                      ? LoadingLineStatus.active
                      : LoadingLineStatus.waiting,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One loading line with its 16 px leading mark.
final class LoadingLine extends StatelessWidget {
  /// Creates a [LoadingLine].
  const LoadingLine({required this.label, required this.status, super.key});

  /// Step text from `app_az.arb`.
  final String label;

  /// How the line is drawn.
  final LoadingLineStatus status;

  @override
  Widget build(BuildContext context) {
    final (color, weight) = switch (status) {
      LoadingLineStatus.done => (AppColors.okText, FontWeight.normal),
      LoadingLineStatus.active => (AppColors.primary, FontWeight.bold),
      LoadingLineStatus.waiting => (AppColors.muted, FontWeight.normal),
    };
    return Row(
      spacing: AppSpacing.s8,
      children: [
        SizedBox.square(
          dimension: AppSizes.icon,
          child: switch (status) {
            LoadingLineStatus.done => const Icon(
              AppIcons.check,
              color: AppColors.okText,
            ),
            LoadingLineStatus.active => const CircularProgressIndicator(
              strokeWidth: AppSizes.loadingStroke,
              color: AppColors.primary,
            ),
            LoadingLineStatus.waiting => null,
          },
        ),
        Text(
          label,
          style: AppText.body.copyWith(color: color, fontWeight: weight),
        ),
      ],
    );
  }
}
