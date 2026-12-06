import 'package:flutter/material.dart';
import 'package:rating_core/rating_core.dart';

import '../l10n/app_localizations.dart';

/// Seed colour of the app (calm blue; contrast is enforced by the scheme).
const Color _seed = Color(0xFF1F4E79);

/// Material 3 theme (blueprint Interface section, D-036): every text style
/// is at least 14 points, colours use the maximum contrast level, and each
/// issue severity has its own icon and colour so meaning never rests on
/// colour alone.
ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: _seed, contrastLevel: 1);
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  return base.copyWith(
    textTheme: _atLeast14(base.textTheme),
    navigationRailTheme: NavigationRailThemeData(
      labelType: NavigationRailLabelType.all,
      selectedLabelTextStyle: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
      unselectedLabelTextStyle: const TextStyle(fontSize: 15),
      indicatorColor: scheme.primaryContainer,
    ),
    extensions: <ThemeExtension<dynamic>>[SeverityTokens.forScheme(scheme)],
  );
}

TextTheme _atLeast14(TextTheme t) => t.copyWith(
  titleSmall: t.titleSmall?.copyWith(fontSize: 15),
  bodyLarge: t.bodyLarge?.copyWith(fontSize: 16),
  bodyMedium: t.bodyMedium?.copyWith(fontSize: 15),
  bodySmall: t.bodySmall?.copyWith(fontSize: 14),
  labelLarge: t.labelLarge?.copyWith(fontSize: 15),
  labelMedium: t.labelMedium?.copyWith(fontSize: 14),
  labelSmall: t.labelSmall?.copyWith(fontSize: 14),
);

/// Icon and colours for one severity.
@immutable
final class SeverityToken {
  /// Creates a [SeverityToken].
  const SeverityToken({
    required this.icon,
    required this.foreground,
    required this.background,
  });

  /// Icon shown next to the severity text.
  final IconData icon;

  /// Text and icon colour.
  final Color foreground;

  /// Badge background colour.
  final Color background;
}

/// Severity tokens as a theme extension.
@immutable
final class SeverityTokens extends ThemeExtension<SeverityTokens> {
  /// Creates [SeverityTokens].
  const SeverityTokens({
    required this.blocking,
    required this.needsConfirmation,
    required this.info,
  });

  /// Tokens derived from [scheme]'s high-contrast container pairs.
  factory SeverityTokens.forScheme(ColorScheme scheme) => SeverityTokens(
    blocking: SeverityToken(
      icon: Icons.block,
      foreground: scheme.onErrorContainer,
      background: scheme.errorContainer,
    ),
    needsConfirmation: SeverityToken(
      icon: Icons.help_outline,
      foreground: scheme.onTertiaryContainer,
      background: scheme.tertiaryContainer,
    ),
    info: SeverityToken(
      icon: Icons.info_outline,
      foreground: scheme.onSecondaryContainer,
      background: scheme.secondaryContainer,
    ),
  );

  /// Hard stop.
  final SeverityToken blocking;

  /// Needs the user's confirmation and reason.
  final SeverityToken needsConfirmation;

  /// Informational.
  final SeverityToken info;

  /// The token for [severity].
  SeverityToken of(IssueSeverity severity) => switch (severity) {
    IssueSeverity.blocking => blocking,
    IssueSeverity.needsConfirmation => needsConfirmation,
    IssueSeverity.info => info,
  };

  @override
  SeverityTokens copyWith({
    SeverityToken? blocking,
    SeverityToken? needsConfirmation,
    SeverityToken? info,
  }) => SeverityTokens(
    blocking: blocking ?? this.blocking,
    needsConfirmation: needsConfirmation ?? this.needsConfirmation,
    info: info ?? this.info,
  );

  // Tokens are discrete (icons cannot blend), so switch halfway.
  @override
  SeverityTokens lerp(SeverityTokens? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

/// The ARB text for [severity] (shown with its icon).
String severityLabel(AppLocalizations l10n, IssueSeverity severity) =>
    switch (severity) {
      IssueSeverity.blocking => l10n.severityBlocking,
      IssueSeverity.needsConfirmation => l10n.severityNeedsConfirmation,
      IssueSeverity.info => l10n.severityInfo,
    };
