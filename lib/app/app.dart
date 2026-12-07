import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rating_core/rating_core.dart';

import '../features/employees/employees_page.dart';
import '../features/history/history_page.dart';
import '../features/rating/rating_controller.dart';
import '../features/rating/rating_page.dart';
import '../features/rating/rating_state.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import '../widgets/app_toast.dart';
import 'error_boundary.dart';
import 'failure_l10n.dart';
import 'providers.dart';
import 'recovery_notice.dart';
import 'shell/app_sidebar.dart';
import 'shell/header_bar.dart';
import 'shell/step_strip.dart';

/// Smallest window the layout supports (DESIGN.md Step 1).
const Size minWindowSize = AppSizes.windowMin;

/// Window size at start (DESIGN.md Step 1).
const Size initialWindowSize = AppSizes.windowInitial;

/// Root widget for the FinSoft Rating Windows desktop application. Must sit
/// under a `ProviderScope`.
class FinSoftRatingApp extends StatelessWidget {
  /// Creates the root application widget.
  const FinSoftRatingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: buildAppTheme(),
      locale: appLocale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      debugShowCheckedModeBanner: false,
      home: const _StartupGate(),
    );
  }
}

/// Shows the shell only after a successful start; otherwise a loading view
/// or the startup error screen (never a half-working app).
final class _StartupGate extends ConsumerWidget {
  const _StartupGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return switch (ref.watch(startupProvider)) {
      AsyncData(value: Ok()) => const RecoveryNotice(child: AppShell()),
      AsyncData(value: Err(:final error)) => _StartupErrorView(
        message: startupFailureMessage(l10n, error.code),
        code: error.displayCode,
      ),
      AsyncError(:final error) => _StartupErrorView(
        message: l10n.failureUnknown,
        code: error.runtimeType.toString(),
      ),
      _ => _StartupLoadingView(text: l10n.startupLoading),
    };
  }
}

final class _StartupLoadingView extends StatelessWidget {
  const _StartupLoadingView({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: AppSpacing.s16),
            Text(text),
          ],
        ),
      ),
    );
  }
}

final class _StartupErrorView extends StatelessWidget {
  const _StartupErrorView({required this.message, required this.code});

  final String message;
  final String code;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      color: theme.colorScheme.error,
                      size: 32,
                    ),
                    const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      child: Text(
                        l10n.startupErrorTitle,
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s16),
                Text(message),
                const SizedBox(height: AppSpacing.s8),
                Text(l10n.startupErrorHint),
                const SizedBox(height: AppSpacing.s16),
                SelectableText(l10n.errorCode(code)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The main window (DESIGN.md Step 6): the sidebar, then the main column
/// with the unexpected-error banner, the header bar, the step strip on
/// Bugün only, and the white content card. Toasts draw over everything.
final class AppShell extends ConsumerWidget {
  /// Creates the [AppShell].
  const AppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final page = ref.watch(selectedPageProvider);
    final rating = ref.watch(ratingControllerProvider);
    // The review keeps Bugün selected but has its own title and no strip.
    final inReview =
        page == AppPage.rating && rating is RatingChecked && rating.reviewOpen;
    return Scaffold(
      body: ToastHost(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AppSidebar(),
            Expanded(
              child: Padding(
                padding: AppSizes.mainPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.s8,
                  children: [
                    const UnexpectedErrorBanner(),
                    HeaderBar(
                      title: l10n.headerTitle(
                        inReview ? l10n.reviewTitle : pageLabel(l10n, page),
                      ),
                    ),
                    if (page == AppPage.rating && !inReview)
                      StepStrip(statuses: stepStatusesFor(rating)),
                    Expanded(
                      child: _ContentCard(
                        fill: inReview,
                        child: switch (page) {
                          AppPage.rating => const RatingPage(),
                          AppPage.employees => const EmployeesPage(),
                          AppPage.history => const HistoryPage(),
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// White card, radius 8, padding 14, scrolling vertically when needed.
/// The review ([fill]) gets the card's full height and scrolls its own
/// panes instead.
final class _ContentCard extends StatelessWidget {
  const _ContentCard({required this.child, this.fill = false});

  final Widget child;
  final bool fill;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: fill
          ? Padding(padding: const EdgeInsets.all(AppSpacing.s14), child: child)
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.s14),
              child: Align(alignment: Alignment.topLeft, child: child),
            ),
    );
  }
}
