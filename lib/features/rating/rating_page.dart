import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../theme/tokens.dart';

import 'rating_controller.dart';
import 'rating_state.dart';
import 'widgets/correction_banner.dart';
import 'widgets/correction_gate.dart';
import 'widgets/drop_intake_view.dart';
import 'widgets/loading_view.dart';
import 'widgets/preview_view.dart';
import 'widgets/rating_status_views.dart';
import 'widgets/result_view.dart';
import 'widgets/review_view.dart';

/// The Rating page (embeddable). Shows the view for the current
/// [RatingState]; every action goes through [RatingController].
final class RatingPage extends ConsumerWidget {
  /// Creates the [RatingPage].
  const RatingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(ratingControllerProvider);
    final target = ref.watch(correctionTargetProvider);
    final stage = _stage(state);
    // The banner stays above every stage until approval or "çıx"; the
    // full-page review has its own bar.
    if (target == null || state is RatingChecked && state.reviewOpen) {
      return stage;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.s12,
      children: [
        CorrectionBanner(target: target),
        stage,
      ],
    );
  }

  static Widget _stage(RatingState state) {
    return switch (state) {
      RatingIdle(:final notice) => DropIntakeView(notice: notice),
      RatingChecking() => CheckingView(state: state),
      RatingFailed() => FailedView(state: state),
      RatingNeedsDate() => DateSelectionView(state: state),
      RatingLayoutUnrecognized() => LayoutUnrecognizedView(state: state),
      RatingPreview() => PreviewView(state: state),
      RatingLoading() => LoadingView(state: state),
      RatingChecked(reviewOpen: true) => ReviewView(state: state),
      RatingChecked() => CorrectionGate(
        state: state,
        child: ResultView(state: state),
      ),
    };
  }
}
