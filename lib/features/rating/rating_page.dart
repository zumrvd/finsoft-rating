import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../page_frame.dart';
import 'rating_controller.dart';
import 'rating_state.dart';
import 'widgets/drop_intake_view.dart';
import 'widgets/rating_status_views.dart';

/// The Rating page (embeddable). Shows the view for the current
/// [RatingState]; every action goes through [RatingController].
final class RatingPage extends ConsumerWidget {
  /// Creates the [RatingPage].
  const RatingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(ratingControllerProvider);
    return PageFrame(
      title: l10n.ratingPageTitle,
      child: switch (state) {
        RatingIdle(:final notice) => DropIntakeView(notice: notice),
        RatingChecking() => CheckingView(state: state),
        RatingFailed() => FailedView(state: state),
        RatingNeedsDate() => DateSelectionView(state: state),
        RatingLayoutUnrecognized() => LayoutUnrecognizedView(state: state),
        RatingChecked() => CheckedView(state: state),
      },
    );
  }
}
