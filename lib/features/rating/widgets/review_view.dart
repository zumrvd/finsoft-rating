import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../theme/tokens.dart';
import '../rating_controller.dart';
import '../rating_state.dart';
import 'review_comparison_view.dart';
import 'review_issues_view.dart';

/// "Sürətli yoxlama": while issues remain it lists them (blocking first),
/// and once the day is ready it shows the two-file comparison.
final class ReviewView extends ConsumerWidget {
  /// Creates a [ReviewView].
  const ReviewView({required this.state, super.key});

  /// The checked day.
  final RatingChecked state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (state.review != null) return ReviewComparisonView(state: state);
    final l10n = AppLocalizations.of(context);
    final runDate = state.checked.ranking.runDate;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: AppSizes.reviewBarHeight,
          child: Row(
            spacing: AppSpacing.s12,
            children: [
              TextButton.icon(
                onPressed: () => ref
                    .read(ratingControllerProvider.notifier)
                    .setReviewOpen(false),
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
        Expanded(child: ReviewIssuesView(state: state)),
      ],
    );
  }
}
