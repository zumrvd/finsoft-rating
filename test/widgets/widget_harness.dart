import 'package:finsoft_rating/app/app_locale.dart';
import 'package:finsoft_rating/l10n/app_localizations.dart';
import 'package:finsoft_rating/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The ARB strings, for expectations.
final AppLocalizations l10n = lookupAppLocalizations(appLocale);

/// Pumps [child] inside the app theme, locale and a provider scope.
Future<void> pumpInApp(WidgetTester tester, Widget child) async {
  await tester.binding.setSurfaceSize(const Size(1200, 800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: buildAppTheme(),
        locale: appLocale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: child),
      ),
    ),
  );
  await tester.pump();
}

/// The nearest coloured box decoration above [finder] (cell borders are
/// drawn as uncoloured foreground decorations and are skipped).
BoxDecoration decorationOf(WidgetTester tester, Finder finder) => tester
    .widgetList<DecoratedBox>(
      find.ancestor(of: finder, matching: find.byType(DecoratedBox)),
    )
    .map((box) => box.decoration)
    .whereType<BoxDecoration>()
    .firstWhere((d) => d.color != null);
