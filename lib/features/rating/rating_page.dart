import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'rating_controller.dart';
import 'rating_state.dart';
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
