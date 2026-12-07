import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/tokens.dart';

/// One toast request. The [id] makes a repeated text count as new.
@immutable
final class ToastMessage {
  /// Creates a [ToastMessage].
  const ToastMessage(this.id, this.text);

  /// Increases with every request.
  final int id;

  /// Text from `app_az.arb`.
  final String text;
}

/// Holds the toast to show; any widget can call [show].
final class ToastNotifier extends Notifier<ToastMessage?> {
  int _next = 0;

  @override
  ToastMessage? build() => null;

  /// Shows [text] (replacing any toast on screen and restarting its time).
  void show(String text) => state = ToastMessage(_next++, text);

  /// Hides the toast if it is still [message].
  void hide(ToastMessage message) {
    if (state?.id == message.id) state = null;
  }
}

/// The current toast.
final toastProvider = NotifierProvider<ToastNotifier, ToastMessage?>(
  ToastNotifier.new,
);

/// Draws the current toast over [child]: bottom centre, 18 px above the
/// bottom, fading in over 200 ms and staying 2200 ms (DESIGN.md Step 7).
final class ToastHost extends ConsumerStatefulWidget {
  /// Creates a [ToastHost].
  const ToastHost({required this.child, super.key});

  /// The content under the toast.
  final Widget child;

  @override
  ConsumerState<ToastHost> createState() => _ToastHostState();
}

final class _ToastHostState extends ConsumerState<ToastHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fade;
  Timer? _timer;
  // The text stays drawn while it fades out after the provider clears.
  String? _shown;

  @override
  void initState() {
    super.initState();
    _fade = AnimationController(vsync: this, duration: AppDurations.toastFade);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _fade.dispose();
    super.dispose();
  }

  void _onMessage(ToastMessage? message) {
    _timer?.cancel();
    if (message == null) {
      _fade.reverse().whenComplete(() {
        if (mounted && ref.read(toastProvider) == null) {
          setState(() => _shown = null);
        }
      });
      return;
    }
    setState(() => _shown = message.text);
    _fade.forward();
    _timer = Timer(
      AppDurations.toastFade + AppDurations.toastStay,
      () => ref.read(toastProvider.notifier).hide(message),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(toastProvider, (_, next) => _onMessage(next));
    final shown = _shown;
    return Stack(
      children: [
        Positioned.fill(child: widget.child),
        if (shown != null)
          Positioned(
            left: 0,
            right: 0,
            bottom: AppSizes.toastBottom,
            child: IgnorePointer(
              child: Center(
                child: FadeTransition(
                  opacity: _fade,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.selectedRow,
                      borderRadius: BorderRadius.circular(AppRadii.header),
                    ),
                    child: Padding(
                      padding: AppSizes.toastPadding,
                      child: Text(shown, style: AppText.toast),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
