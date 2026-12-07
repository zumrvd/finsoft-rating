import 'package:flutter/material.dart';
import 'package:rating_core/rating_core.dart';

import '../l10n/app_localizations.dart';
import 'tokens.dart';

/// The app theme (DESIGN.md Step 1): Material 2, Montserrat with an Arial
/// fallback, 15 px primary2 body text, no ripple, an always-visible 8 px
/// scrollbar, and one icon and colour pair per issue severity so meaning
/// never rests on colour alone.
ThemeData buildAppTheme() {
  const scheme = ColorScheme.light(
    primary: AppColors.primary,
    onPrimary: AppColors.white,
    secondary: AppColors.primary2,
    onSecondary: AppColors.white,
    surface: AppColors.white,
    onSurface: AppColors.primary2,
    error: AppColors.errText,
    onError: AppColors.white,
  );
  final base = ThemeData(
    useMaterial3: false,
    colorScheme: scheme,
    fontFamily: AppFonts.family,
    fontFamilyFallback: AppFonts.fallback,
  );
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.pageBg,
    textTheme: _twoWeights(base.textTheme),
    splashFactory: NoSplash.splashFactory,
    splashColor: AppColors.none,
    highlightColor: AppColors.none,
    hoverColor: AppColors.none,
    iconTheme: const IconThemeData(
      size: AppSizes.icon,
      color: AppColors.primary2,
    ),
    scrollbarTheme: const ScrollbarThemeData(
      thickness: WidgetStatePropertyAll(AppSizes.scrollbarThickness),
      thumbColor: WidgetStatePropertyAll(AppColors.primary2),
      trackColor: WidgetStatePropertyAll(AppColors.scrollTrack),
      thumbVisibility: WidgetStatePropertyAll(true),
      trackVisibility: WidgetStatePropertyAll(true),
    ),
    extensions: const <ThemeExtension<dynamic>>[SeverityTokens.guide],
  );
}

/// Material 2 typography uses w300 and w500; the guide allows only normal
/// and bold, so lighter weights become normal and heavier ones bold. Body
/// text takes the guide's body token.
TextTheme _twoWeights(TextTheme t) {
  TextStyle? fix(TextStyle? s) => s?.copyWith(
    fontWeight: (s.fontWeight ?? FontWeight.normal).value >= 500
        ? FontWeight.bold
        : FontWeight.normal,
    color: AppColors.primary2,
  );
  return t.copyWith(
    displayLarge: fix(t.displayLarge),
    displayMedium: fix(t.displayMedium),
    displaySmall: fix(t.displaySmall),
    headlineLarge: fix(t.headlineLarge),
    headlineMedium: fix(t.headlineMedium),
    headlineSmall: fix(t.headlineSmall),
    titleLarge: fix(t.titleLarge),
    titleMedium: fix(t.titleMedium),
    titleSmall: fix(t.titleSmall),
    bodyLarge: fix(t.bodyLarge),
    bodySmall: fix(t.bodySmall),
    labelLarge: fix(t.labelLarge),
    labelMedium: fix(t.labelMedium),
    labelSmall: fix(t.labelSmall),
    bodyMedium: t.bodyMedium?.merge(AppText.body),
  );
}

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

  /// The guide's pairs: red for blocking, orange for confirmations and the
  /// blue pill for information.
  static const SeverityTokens guide = SeverityTokens(
    blocking: SeverityToken(
      icon: AppIcons.xcircle,
      foreground: AppColors.errText,
      background: AppColors.errRow,
    ),
    needsConfirmation: SeverityToken(
      icon: AppIcons.warn,
      foreground: AppColors.warnText,
      background: AppColors.warnRow,
    ),
    info: SeverityToken(
      icon: AppIcons.info,
      foreground: AppColors.primary,
      background: AppColors.chipBlue,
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
