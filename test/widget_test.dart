import 'package:finsoft_rating/app/app.dart';
import 'package:finsoft_rating/app/providers.dart';
import 'package:finsoft_rating/app/startup.dart';
import 'package:finsoft_rating/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';

void main() {
  testWidgets('FinSoftRatingApp renders Azerbaijani text from the ARB file', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          startupProvider.overrideWith(
            (ref) async => const Err(
              StartupFailure(code: StartupFailureCode.dataFolderUnavailable),
            ),
          ),
        ],
        child: const FinSoftRatingApp(),
      ),
    );
    await tester.pumpAndSettle();
    final l10n = lookupAppLocalizations(appLocale);

    expect(find.text(l10n.startupErrorTitle), findsOneWidget);
    expect(find.text(l10n.startupFailureDataFolder), findsOneWidget);
  });
}
