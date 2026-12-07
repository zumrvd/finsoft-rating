import 'package:finsoft_rating/theme/tokens.dart';
import 'package:finsoft_rating/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'widget_harness.dart';

const _label = 'x';

Material _material(WidgetTester tester) => tester
    .widgetList<Material>(
      find.ancestor(of: find.text(_label), matching: find.byType(Material)),
    )
    .first;

RoundedRectangleBorder _shape(WidgetTester tester) =>
    _material(tester).shape! as RoundedRectangleBorder;

TextStyle _text(WidgetTester tester) => DefaultTextStyle.of(
  tester.element(find.text(_label)),
).style.merge(tester.widget<Text>(find.text(_label)).style);

void main() {
  testWidgets('primary: primary background, white bold 13 px text, 34 px '
      'high, radius 4, and the tap reaches the callback', (tester) async {
    var taps = 0;
    await pumpInApp(
      tester,
      Center(
        child: AppButton(label: _label, onPressed: () => taps++),
      ),
    );
    expect(_material(tester).color, AppColors.primary);
    expect(_text(tester).color, AppColors.white);
    expect(_text(tester).fontSize, AppText.button.fontSize);
    expect(_text(tester).fontWeight, FontWeight.bold);
    expect(tester.getSize(find.byType(AppButton)).height, 34);
    expect(_shape(tester).borderRadius, BorderRadius.circular(AppRadii.button));
    await tester.tap(find.text(_label));
    expect(taps, 1);
  });

  testWidgets('outlined has a 1 px primary border on white; strong has 2 px', (
    tester,
  ) async {
    await pumpInApp(
      tester,
      Center(
        child: AppButton(
          label: _label,
          variant: AppButtonVariant.outlined,
          onPressed: () {},
        ),
      ),
    );
    expect(_material(tester).color, AppColors.white);
    expect(_text(tester).color, AppColors.primary);
    expect(_shape(tester).side, const BorderSide(color: AppColors.primary));

    await pumpInApp(
      tester,
      Center(
        child: AppButton(
          label: _label,
          variant: AppButtonVariant.outlinedStrong,
          onPressed: () {},
        ),
      ),
    );
    expect(
      _shape(tester).side,
      const BorderSide(color: AppColors.primary, width: 2),
    );
  });

  testWidgets('danger is white text on errText', (tester) async {
    await pumpInApp(
      tester,
      Center(
        child: AppButton(
          label: _label,
          variant: AppButtonVariant.danger,
          onPressed: () {},
        ),
      ),
    );
    expect(_material(tester).color, AppColors.errText);
    expect(_text(tester).color, AppColors.white);
  });

  testWidgets('without a callback it is disabled: grey colours and no tap', (
    tester,
  ) async {
    await pumpInApp(
      tester,
      const Center(child: AppButton(label: _label, onPressed: null)),
    );
    expect(_material(tester).color, AppColors.disabledBg);
    expect(_text(tester).color, AppColors.disabledText);
    expect(
      _shape(tester).side,
      const BorderSide(color: AppColors.disabledBorder),
    );
    final button = tester.widget<TextButton>(find.byType(TextButton));
    expect(button.enabled, isFalse);
  });

  testWidgets('large is 42 px high and fills the width; the icon is 16 px '
      'with a 6 px gap', (tester) async {
    await pumpInApp(
      tester,
      SizedBox(
        width: 300,
        child: AppButton(
          label: _label,
          icon: AppIcons.upload,
          large: true,
          onPressed: () {},
        ),
      ),
    );
    final size = tester.getSize(find.byType(AppButton));
    expect(size.height, 42);
    expect(size.width, 300);
    final icon = tester.widget<Icon>(find.byIcon(AppIcons.upload));
    expect(icon.size, AppSizes.icon);
    final gap =
        tester.getTopLeft(find.text(_label)).dx -
        tester.getTopRight(find.byIcon(AppIcons.upload)).dx;
    expect(gap, 6);
  });
}
