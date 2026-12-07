import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../widgets/app_button.dart';
import '../widgets/app_dialog.dart';
import 'providers.dart';

/// Tells the user once, after the shell first shows, what startup recovery
/// did (S25): unapproved work that was closed, draft files deleted or kept,
/// or a recovery that must be retried. Nothing is shown after a clean
/// start.
final class RecoveryNotice extends ConsumerStatefulWidget {
  /// Creates a [RecoveryNotice] around [child].
  const RecoveryNotice({required this.child, super.key});

  /// The app shell.
  final Widget child;

  @override
  ConsumerState<RecoveryNotice> createState() => _RecoveryNoticeState();
}

final class _RecoveryNoticeState extends ConsumerState<RecoveryNotice> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _show());
  }

  Future<void> _show() async {
    if (!mounted) return;
    final report = ref.read(startedAppProvider).recovery;
    if (!report.hasNotice) return;
    final l10n = ref.read(appLocalizationsProvider);
    final lines = [
      if (report.quarantinedDates.isNotEmpty)
        l10n.recoveryBody(
          report.quarantinedDates.map((d) => d.toIsoString()).join(', '),
        ),
      if (report.removedFiles.isNotEmpty)
        l10n.recoveryRemoved(report.removedFiles.join(', ')),
      if (report.keptFiles.isNotEmpty)
        l10n.recoveryKept(report.keptFiles.join(', ')),
      if (report.failure != null) l10n.recoveryFailed,
    ];
    await showAppDialog<void>(
      context: context,
      title: l10n.recoveryTitle,
      body: lines.join('\n'),
      barrierDismissible: true,
      actionsBuilder: (dialog) => [
        AppButton(
          key: const ValueKey('recovery-ok'),
          label: l10n.recoveryOk,
          autofocus: true,
          onPressed: () => Navigator.of(dialog).pop(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
