import 'package:finsoft_rating/theme/tokens.dart';
import 'package:finsoft_rating/widgets/app_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'widget_harness.dart';

void main() {
  final cases = <AppPillVariant, (Color, Color)>{
    AppPillVariant.blue: (AppColors.chipBlue, AppColors.primary),
    AppPillVariant.ok: (AppColors.okBg, AppColors.okText),
    AppPillVariant.warn: (AppColors.warnRow, AppColors.warnText),
    AppPillVariant.err: (AppColors.errRow, AppColors.errText),
  };
  for (final MapEntry(key: variant, value: (bg, fg)) in cases.entries) {
    testWidgets('${variant.name} pill: 22 px, fully rounded, chip text', (
      tester,
    ) async {
      await pumpInApp(
        tester,
        Center(
          child: AppPill(label: 'p', variant: variant, icon: AppIcons.check),
        ),
      );
      expect(tester.getSize(find.byType(AppPill)).height, 22);
      final deco = decorationOf(tester, find.text('p'));
      expect(deco.color, bg);
      expect(deco.borderRadius, BorderRadius.circular(AppRadii.pill));
      final text = tester.widget<Text>(find.text('p')).style!;
      expect(text.color, fg);
      expect(text.fontSize, AppText.chip.fontSize);
      expect(text.fontWeight, FontWeight.bold);
      expect(tester.widget<Icon>(find.byIcon(AppIcons.check)).color, fg);
    });
  }
}
