import 'package:finsoft_rating/app/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('FinSoftRatingApp renders placeholder text', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const FinSoftRatingApp());

    expect(find.text('FinSoft Rating (ilkin skelet)'), findsOneWidget);
  });
}
