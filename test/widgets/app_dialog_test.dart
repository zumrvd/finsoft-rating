import 'package:finsoft_rating/theme/tokens.dart';
import 'package:finsoft_rating/widgets/app_button.dart';
import 'package:finsoft_rating/widgets/app_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'widget_harness.dart';

void main() {
  testWidgets('the dialog: 40% black barrier, 460 px white card, radius 8, '
      'padding 20, guide title and body, buttons right-aligned 8 px apart '
      '16 px below the body', (tester) async {
    bool? result;
    await pumpInApp(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await showAppDialog<bool>(
            context: context,
            title: 'T',
            body: 'B',
            actionsBuilder: (context) => [
              AppButton(
                label: 'no',
                variant: AppButtonVariant.outlined,
                onPressed: () => Navigator.of(context).pop(false),
              ),
              AppButton(
                label: 'yes',
                onPressed: () => Navigator.of(context).pop(true),
              ),
            ],
          ),
          child: const SizedBox(width: 40, height: 40),
        ),
      ),
    );
    await tester.tap(find.byType(TextButton).first);
    await tester.pumpAndSettle();

    final barrier = tester.widget<ModalBarrier>(find.byType(ModalBarrier).last);
    expect(barrier.color, AppColors.barrier);

    final card = find.byType(AppDialog);
    expect(tester.getSize(card).width, AppSizes.dialogWidth);
    final deco = decorationOf(tester, find.text('T'));
    expect(deco.color, AppColors.white);
    expect(deco.borderRadius, BorderRadius.circular(AppRadii.card));
    final cardRect = tester.getRect(card);
    final title = tester.getRect(find.text('T'));
    expect(title.left - cardRect.left, 20);
    expect(title.top - cardRect.top, 20);

    final titleStyle = tester.widget<Text>(find.text('T')).style!;
    expect(titleStyle.fontSize, 16);
    expect(titleStyle.fontWeight, FontWeight.bold);
    expect(titleStyle.color, AppColors.primary2);
    final bodyStyle = tester.widget<Text>(find.text('B')).style!;
    expect(bodyStyle.fontSize, 13);
    expect(bodyStyle.color, AppColors.gridText);
    expect(bodyStyle.height, 1.5);

    final no = tester.getRect(find.byType(AppButton).first);
    final yes = tester.getRect(find.byType(AppButton).last);
    expect(cardRect.right - yes.right, 20);
    expect(yes.left - no.right, 8);
    expect(no.top - tester.getRect(find.text('B')).bottom, 16);

    await tester.tap(find.text('yes'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
    expect(find.byType(AppDialog), findsNothing);
  });
}
