import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';

/// The History page (embeddable). S21 placeholder; S29–S30 add the run
/// list, detail, Verify and corrected versions.
final class HistoryPage extends ConsumerWidget {
  /// Creates the [HistoryPage].
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Text(l10n.historyPagePlaceholder);
  }
}
