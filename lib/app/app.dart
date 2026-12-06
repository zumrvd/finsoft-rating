import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rating_core/rating_core.dart';

import '../features/employees/employees_page.dart';
import '../features/history/history_page.dart';
import '../features/rating/rating_page.dart';
import '../l10n/app_localizations.dart';
import 'error_boundary.dart';
import 'failure_l10n.dart';
import 'providers.dart';
import 'theme.dart';

/// Smallest window the layout supports (blueprint Interface section).
const Size minWindowSize = Size(1000, 650);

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
      AsyncData(value: Ok()) => const AppShell(),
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
            const SizedBox(height: 16),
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
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.startupErrorTitle,
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(message),
                const SizedBox(height: 8),
                Text(l10n.startupErrorHint),
                const SizedBox(height: 16),
                SelectableText(l10n.errorCode(code)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The main window: side navigation with the three pages and the gear
/// button, plus the unexpected-error banner.
final class AppShell extends ConsumerWidget {
  /// Creates the [AppShell].
  const AppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final page = ref.watch(selectedPageProvider);
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: page.index,
            onDestinationSelected: (i) => ref
                .read(selectedPageProvider.notifier)
                .select(AppPage.values[i]),
            destinations: [
              NavigationRailDestination(
                icon: const Icon(Icons.leaderboard_outlined),
                selectedIcon: const Icon(Icons.leaderboard),
                label: Text(l10n.navRating),
              ),
              NavigationRailDestination(
                icon: const Icon(Icons.people_outline),
                selectedIcon: const Icon(Icons.people),
                label: Text(l10n.navEmployees),
              ),
              NavigationRailDestination(
                icon: const Icon(Icons.history_outlined),
                selectedIcon: const Icon(Icons.history),
                label: Text(l10n.navHistory),
              ),
            ],
            trailing: Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: IconButton(
                    icon: const Icon(Icons.settings_outlined),
                    tooltip: l10n.settingsTitle,
                    onPressed: () => _showSettings(context),
                  ),
                ),
              ),
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: Column(
              children: [
                const UnexpectedErrorBanner(),
                Expanded(
                  child: switch (page) {
                    AppPage.rating => const RatingPage(),
                    AppPage.employees => const EmployeesPage(),
                    AppPage.history => const HistoryPage(),
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Placeholder until the settings dialog (S31).
  Future<void> _showSettings(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) {
      final l10n = AppLocalizations.of(context);
      return AlertDialog(
        title: Text(l10n.settingsTitle),
        content: Text(l10n.settingsPlaceholder),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.actionClose),
          ),
        ],
      );
    },
  );
}
