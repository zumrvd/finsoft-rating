import 'dart:io';

import 'package:finsoft_rating/app/app_locale.dart';
import 'package:finsoft_rating/l10n/app_localizations.dart';
import 'package:finsoft_rating/theme/app_theme.dart';
import 'package:finsoft_rating/theme/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';

final AppLocalizations l10n = lookupAppLocalizations(appLocale);

void main() {
  final theme = buildAppTheme();

  test('the theme is Material 2 with Montserrat, Arial fallback and the '
      'page background', () {
    expect(theme.useMaterial3, isFalse);
    expect(theme.textTheme.bodyMedium!.fontFamily, AppFonts.family);
    expect(theme.textTheme.bodyMedium!.fontFamilyFallback, AppFonts.fallback);
    expect(theme.scaffoldBackgroundColor, AppColors.pageBg);
    expect(theme.colorScheme.primary, AppColors.primary);
    expect(theme.colorScheme.error, AppColors.errText);
  });

  test('default text is the body token and only two weights exist', () {
    final body = theme.textTheme.bodyMedium!;
    expect(body.fontSize, AppText.body.fontSize);
    expect(body.color, AppText.body.color);
    expect(body.height, AppText.body.height);
    final t = theme.textTheme;
    for (final style in [
      t.displayLarge,
      t.displayMedium,
      t.displaySmall,
      t.headlineLarge,
      t.headlineMedium,
      t.headlineSmall,
      t.titleLarge,
      t.titleMedium,
      t.titleSmall,
      t.bodyLarge,
      t.bodyMedium,
      t.bodySmall,
      t.labelLarge,
      t.labelMedium,
      t.labelSmall,
    ]) {
      expect(style!.fontWeight, anyOf(FontWeight.normal, FontWeight.bold));
      expect(style.fontFamily, AppFonts.family);
    }
  });

  test('there is no ripple, highlight or hover colour', () {
    expect(theme.splashFactory, NoSplash.splashFactory);
    expect(theme.highlightColor, Colors.transparent);
    expect(theme.hoverColor, Colors.transparent);
    expect(theme.splashColor, Colors.transparent);
  });

  test('the scrollbar is 8 px, primary2 on #F2F2F2 and always visible', () {
    final s = theme.scrollbarTheme;
    expect(s.thickness!.resolve({}), AppSizes.scrollbarThickness);
    expect(s.thumbColor!.resolve({}), AppColors.primary2);
    expect(s.trackColor!.resolve({}), AppColors.scrollTrack);
    expect(s.thumbVisibility!.resolve({}), isTrue);
    expect(s.trackVisibility!.resolve({}), isTrue);
  });

  test('severities use the guide colours, each with its own icon and an '
      'ARB label', () {
    final tokens = theme.extension<SeverityTokens>()!;
    expect(tokens.blocking.foreground, AppColors.errText);
    expect(tokens.blocking.background, AppColors.errRow);
    expect(tokens.blocking.icon, AppIcons.xcircle);
    expect(tokens.needsConfirmation.foreground, AppColors.warnText);
    expect(tokens.needsConfirmation.background, AppColors.warnRow);
    expect(tokens.needsConfirmation.icon, AppIcons.warn);
    expect(tokens.info.foreground, AppColors.primary);
    expect(tokens.info.background, AppColors.chipBlue);
    final icons = {for (final s in IssueSeverity.values) tokens.of(s).icon};
    expect(icons, hasLength(IssueSeverity.values.length));
    expect(severityLabel(l10n, IssueSeverity.blocking), l10n.severityBlocking);
    expect(
      severityLabel(l10n, IssueSeverity.needsConfirmation),
      l10n.severityNeedsConfirmation,
    );
    expect(severityLabel(l10n, IssueSeverity.info), l10n.severityInfo);
  });

  test('Montserrat Regular is bundled once with its OFL licence and '
      'registered at weight 400 only', () {
    final font = File('assets/fonts/Montserrat-Regular.ttf');
    expect(font.existsSync(), isTrue);
    // TrueType files start with the 0x00010000 version tag.
    expect(font.readAsBytesSync().take(4), [0, 1, 0, 0]);
    expect(
      File('assets/fonts/OFL.txt').readAsStringSync(),
      contains('SIL Open Font License, Version 1.1'),
    );
    final fonts = Directory('assets/fonts')
        .listSync()
        .map((f) => f.uri.pathSegments.last)
        .where((n) => n.endsWith('.ttf') || n.endsWith('.otf'));
    expect(fonts, ['Montserrat-Regular.ttf']);

    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(
      pubspec,
      contains(
        '  fonts:\n'
        '    - family: Montserrat\n'
        '      fonts:\n'
        '        - asset: assets/fonts/Montserrat-Regular.ttf\n'
        '          weight: 400\n',
      ),
    );
  });
}
