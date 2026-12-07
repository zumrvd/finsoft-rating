import 'package:finsoft_rating/theme/tokens.dart';
import 'package:finsoft_rating/widgets/app_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'widget_harness.dart';

final class _Trigger extends ConsumerWidget {
  const _Trigger();

  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton(
    onPressed: () => ref.read(toastProvider.notifier).show('t'),
    child: const SizedBox(width: 40, height: 40),
  );
}

double _opacity(WidgetTester tester) => tester
    .widget<FadeTransition>(
      find
          .ancestor(of: find.text('t'), matching: find.byType(FadeTransition))
          .first,
    )
    .opacity
    .value;

void main() {
  testWidgets('a toast fades in over 200 ms at the bottom centre, stays '
      '2200 ms, then goes', (tester) async {
    await pumpInApp(tester, const ToastHost(child: Center(child: _Trigger())));
    expect(find.text('t'), findsNothing);

    await tester.tap(find.byType(_Trigger));
    await tester.pump();
    expect(find.text('t'), findsOneWidget);
    expect(_opacity(tester), 0);
    await tester.pump(const Duration(milliseconds: 100));
    expect(_opacity(tester), closeTo(0.5, 0.01));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_opacity(tester), 1);

    final host = tester.getRect(find.byType(ToastHost));
    final toast = tester.getRect(
      find
          .ancestor(of: find.text('t'), matching: find.byType(DecoratedBox))
          .first,
    );
    expect(toast.center.dx, closeTo(host.center.dx, 0.5));
    expect(host.bottom - toast.bottom, AppSizes.toastBottom);
    final deco = decorationOf(tester, find.text('t'));
    expect(deco.color, AppColors.selectedRow);
    expect(deco.borderRadius, BorderRadius.circular(AppRadii.header));
    final style = tester.widget<Text>(find.text('t')).style!;
    expect(style.fontSize, 13);
    expect(style.color, AppColors.white);

    await tester.pump(const Duration(milliseconds: 2199));
    expect(find.text('t'), findsOneWidget);
    expect(_opacity(tester), 1);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('t'), findsNothing);
  });

  testWidgets('a second toast restarts the timer', (tester) async {
    await pumpInApp(tester, const ToastHost(child: Center(child: _Trigger())));
    await tester.tap(find.byType(_Trigger));
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.tap(find.byType(_Trigger));
    await tester.pump(const Duration(milliseconds: 2000));
    expect(find.text('t'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('t'), findsNothing);
  });
}
