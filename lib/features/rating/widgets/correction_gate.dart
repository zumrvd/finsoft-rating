import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/failure_l10n.dart';
import '../../../app/providers.dart';
import '../../../application/use_cases/import_day.dart';
import '../../../widgets/app_toast.dart';
import '../rating_controller.dart';
import '../rating_state.dart';
import 'review_dialogs.dart';

/// Asks once per check, as soon as the result shows, whether to make a
/// corrected version when the date already has a final run (S24). A yes
/// saves the v2 draft; a no leaves the file and returns to the drop zone.
/// Until the yes, the review and `Bitir` stay locked (fail closed).
final class CorrectionGate extends ConsumerStatefulWidget {
  /// Creates a [CorrectionGate] around [child].
  const CorrectionGate({required this.state, required this.child, super.key});

  /// The checked day.
  final RatingChecked state;

  /// The result view.
  final Widget child;

  @override
  ConsumerState<CorrectionGate> createState() => _CorrectionGateState();
}

final class _CorrectionGateState extends ConsumerState<CorrectionGate> {
  // The check already asked about, so a refused save is not asked again
  // in a loop; the locked buttons and "Yeni fayl" remain.
  ImportChecked? _asked;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(CorrectionGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    _schedule();
  }

  void _schedule() {
    final checked = widget.state.checked;
    if (!checked.needsCorrection || identical(_asked, checked)) return;
    _asked = checked;
    WidgetsBinding.instance.addPostFrameCallback((_) => _ask(checked));
  }

  Future<void> _ask(ImportChecked checked) async {
    if (!mounted) return;
    final last = checked.latestFinal!;
    final controller = ref.read(ratingControllerProvider.notifier);
    final yes = await askCorrection(
      context,
      date: last.runDate.toIsoString(),
      version: last.versionNo,
      next: checked.nextVersion ?? last.versionNo + 1,
    );
    if (!yes) {
      await controller.reset();
      return;
    }
    final failure = await controller.confirmCorrection();
    if (failure != null) {
      ref
          .read(toastProvider.notifier)
          .show(failureMessage(ref.read(appLocalizationsProvider), failure));
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
