import 'package:flutter/material.dart';

import '../../features/rating/rating_state.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/tokens.dart';

/// How a step chip is drawn.
enum StepStatus {
  /// Not reached: white with a primary border.
  future,

  /// The current step: primary background.
  active,

  /// Done: okText border and a check icon instead of the number.
  done,
}

/// The chip statuses for the Rating page's [state] (DESIGN.md Step 6):
/// drop → chip 1 active; preview → 1 done, 2 active; loading and result →
/// 1 and 2 done, 3 active.
List<StepStatus> stepStatusesFor(RatingState state) => switch (state) {
  RatingPreview() => const [
    StepStatus.done,
    StepStatus.active,
    StepStatus.future,
  ],
  RatingLoading() || RatingChecked() => const [
    StepStatus.done,
    StepStatus.done,
    StepStatus.active,
  ],
  _ => const [StepStatus.active, StepStatus.future, StepStatus.future],
};

/// The step strip shown above the Bugün content.
final class StepStrip extends StatelessWidget {
  /// Creates a [StepStrip] with one status per step.
  const StepStrip({required this.statuses, super.key});

  /// Statuses of "Fayl", "Yoxlama" and "Nəticə".
  final List<StepStatus> statuses;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final labels = [l10n.stepFile, l10n.stepCheck, l10n.stepResult];
    return Container(
      padding: AppSizes.stripPadding,
      decoration: BoxDecoration(
        color: AppColors.stripBlue,
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: Row(
        spacing: AppSpacing.s8,
        children: [
          for (var i = 0; i < labels.length; i++)
            StepChip(number: i + 1, label: labels[i], status: statuses[i]),
        ],
      ),
    );
  }
}

/// One 26 px step chip.
final class StepChip extends StatelessWidget {
  /// Creates a [StepChip].
  const StepChip({
    required this.number,
    required this.label,
    required this.status,
    super.key,
  });

  /// Step number, shown unless the step is done.
  final int number;

  /// Step name from `app_az.arb`.
  final String label;

  /// How the chip is drawn.
  final StepStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (bg, fg, border) = switch (status) {
      StepStatus.future => (
        AppColors.white,
        AppColors.primary,
        AppColors.primary,
      ),
      StepStatus.active => (
        AppColors.primary,
        AppColors.white,
        AppColors.primary,
      ),
      StepStatus.done => (AppColors.white, AppColors.okText, AppColors.okText),
    };
    final style = AppText.chip.copyWith(color: fg);
    return Semantics(
      selected: status == StepStatus.active,
      child: Container(
        height: AppSizes.stepChipHeight,
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.pillPadH),
        decoration: BoxDecoration(
          color: bg,
          border: Border.all(color: border),
          borderRadius: BorderRadius.circular(AppRadii.button),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: status == StepStatus.done
              ? [
                  Icon(AppIcons.check, size: AppSizes.stepCheckIcon, color: fg),
                  const SizedBox(width: AppSpacing.s4),
                  Text(label, style: style),
                ]
              : [Text(l10n.stepChip(number, label), style: style)],
        ),
      ),
    );
  }
}
