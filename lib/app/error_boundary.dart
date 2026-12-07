import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../theme/tokens.dart';
import 'app_locale.dart';

/// An unexpected error, kept as a code only: the exception text can hold
/// names or amounts, so it is never shown or logged (A-013).
@immutable
final class UnexpectedError {
  /// Creates an [UnexpectedError].
  const UnexpectedError(this.code);

  /// The error's type name, e.g. `StateError`.
  final String code;
}

/// Holds the latest unexpected error until the user dismisses its banner.
final class UnexpectedErrorNotifier extends Notifier<UnexpectedError?> {
  @override
  UnexpectedError? build() => null;

  /// Records [error]; only its type name is kept.
  void report(Object error) =>
      state = UnexpectedError(error.runtimeType.toString());

  /// Hides the banner.
  void dismiss() => state = null;
}

/// The global unexpected-error state shown by the shell.
final unexpectedErrorProvider =
    NotifierProvider<UnexpectedErrorNotifier, UnexpectedError?>(
      UnexpectedErrorNotifier.new,
    );

/// Installs the global error boundary: framework errors
/// (`FlutterError.onError`), uncaught async errors
/// (`PlatformDispatcher.onError`) and failed builds (`ErrorWidget.builder`).
/// Every caught error goes to [report]; the app keeps running and shows a
/// banner, and fallible work keeps returning `Result` values on its own.
void installErrorHandlers(
  void Function(Object error, StackTrace stack) report,
) {
  FlutterError.onError = (details) {
    if (kDebugMode) FlutterError.presentError(details);
    report(details.exception, details.stack ?? StackTrace.empty);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    report(error, stack);
    return true;
  };
  ErrorWidget.builder = appErrorWidgetBuilder;
}

/// Shown in place of a widget that failed to build.
Widget appErrorWidgetBuilder(FlutterErrorDetails details) =>
    const _ErrorPanel();

final class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel();

  @override
  Widget build(BuildContext context) {
    // Looked up directly: this panel can replace a widget above the app's
    // Localizations.
    final l10n = lookupAppLocalizations(appLocale);
    return Material(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline),
              const SizedBox(width: 8),
              Flexible(child: Text(l10n.unexpectedErrorPanel)),
            ],
          ),
        ),
      ),
    );
  }
}

/// The dismissible banner for the latest unexpected error.
final class UnexpectedErrorBanner extends ConsumerWidget {
  /// Creates an [UnexpectedErrorBanner].
  const UnexpectedErrorBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final error = ref.watch(unexpectedErrorProvider);
    if (error == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return MaterialBanner(
      backgroundColor: AppColors.errRow,
      leading: const Icon(AppIcons.xcircle, color: AppColors.errText),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.unexpectedErrorTitle,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.errText,
            ),
          ),
          Text(
            l10n.unexpectedErrorBody,
            style: const TextStyle(color: AppColors.errText),
          ),
          Text(
            l10n.errorCode(error.code),
            style: const TextStyle(color: AppColors.errText),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => ref.read(unexpectedErrorProvider.notifier).dismiss(),
          child: Text(l10n.actionClose),
        ),
      ],
    );
  }
}
