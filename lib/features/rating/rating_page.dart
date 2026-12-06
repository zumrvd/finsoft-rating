import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../page_frame.dart';

/// The Rating page (embeddable). S21 placeholder; S22–S26 add the add-file,
/// checks, issues, preview, export and done states.
final class RatingPage extends ConsumerWidget {
  /// Creates the [RatingPage].
  const RatingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return PageFrame(
      title: l10n.ratingPageTitle,
      child: Text(l10n.ratingPagePlaceholder),
    );
  }
}
