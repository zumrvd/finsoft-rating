import 'package:finsoft_rating/theme/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('colour tokens hold the exact DESIGN.md values', () {
    final expected = <String, (Color, int)>{
      'primary': (AppColors.primary, 0xFF013F7C),
      'primary2': (AppColors.primary2, 0xFF003F7B),
      'pageBg': (AppColors.pageBg, 0xFFE1E1E1),
      'white': (AppColors.white, 0xFFFFFFFF),
      'gridText': (AppColors.gridText, 0xFF333333),
      'zebra': (AppColors.zebra, 0xFFF5F5F5),
      'gridLine': (AppColors.gridLine, 0xFFDDDDDD),
      'selectedRow': (AppColors.selectedRow, 0xFF0D2857),
      'stripBlue': (AppColors.stripBlue, 0xFFECF4FF),
      'chipBlue': (AppColors.chipBlue, 0xFFE8EEFB),
      'muted': (AppColors.muted, 0xFF5B6572),
      'disabledBg': (AppColors.disabledBg, 0xFFEDEDED),
      'disabledBorder': (AppColors.disabledBorder, 0xFFDDDDDD),
      'disabledText': (AppColors.disabledText, 0xFF8A9099),
      'okText': (AppColors.okText, 0xFF1F6B45),
      'okRow': (AppColors.okRow, 0xFFF1F8F4),
      'okCurrent': (AppColors.okCurrent, 0xFFBFE0CE),
      'okBg': (AppColors.okBg, 0xFFE6F3EC),
      'warnText': (AppColors.warnText, 0xFF9A4A06),
      'warnRow': (AppColors.warnRow, 0xFFFDF0E1),
      'warnCurrent': (AppColors.warnCurrent, 0xFFF6C27E),
      'errText': (AppColors.errText, 0xFFB42318),
      'errRow': (AppColors.errRow, 0xFFFDECEA),
      'errCurrent': (AppColors.errCurrent, 0xFFF3A59E),
      'errCell': (AppColors.errCell, 0xFFF6C7C1),
      'doneRow': (AppColors.doneRow, 0xFFEFEFEF),
      'doneText': (AppColors.doneText, 0xFF555C66),
      'doneCurrent': (AppColors.doneCurrent, 0xFFD5D8DD),
      'gold': (AppColors.gold, 0xFFF6B73C),
      'scrollTrack': (AppColors.scrollTrack, 0xFFF2F2F2),
      'pageSizeChip': (AppColors.pageSizeChip, 0xFFE5E5E5),
    };
    for (final MapEntry(:key, value: (color, argb)) in expected.entries) {
      expect(color.toARGB32(), argb, reason: key);
    }
    expect(
      AppColors.inputBorder,
      const Color.fromRGBO(60, 60, 60, 0.26),
      reason: 'inputBorder',
    );
    expect(AppColors.barrier, Colors.black.withValues(alpha: 0.4));
    expect(AppColors.headerSeparator, Colors.white.withValues(alpha: 0.18));
    expect(AppColors.logoBorder, Colors.white.withValues(alpha: 0.55));
    expect(AppColors.logoText, Colors.white.withValues(alpha: 0.8));
  });

  test('text styles follow DESIGN.md and use only normal and bold', () {
    void check(
      String name,
      TextStyle style,
      double size,
      FontWeight weight, {
      Color? color,
      double? height,
    }) {
      expect(style.fontSize, size, reason: '$name size');
      expect(style.fontWeight, weight, reason: '$name weight');
      if (color != null) expect(style.color, color, reason: '$name colour');
      if (height != null) expect(style.height, height, reason: '$name height');
    }

    const n = FontWeight.normal;
    const b = FontWeight.bold;
    check('body', AppText.body, 15, n, color: AppColors.primary2, height: 1.4);
    check(
      'pageTitle',
      AppText.pageTitle,
      18,
      b,
      color: AppColors.primary2,
      height: 1.2,
    );
    check('sidebarLink', AppText.sidebarLink, 14, n, height: 1.5);
    check('sidebarTop', AppText.sidebarTop, 14, b, color: AppColors.white);
    check('userName', AppText.userName, 15, b, color: AppColors.primary);
    check('userRole', AppText.userRole, 11, n, color: AppColors.primary);
    check('workDay', AppText.workDay, 11, n, color: AppColors.errText);
    check('gridCell', AppText.gridCell, 12, n, color: AppColors.gridText);
    check('gridHeader', AppText.gridHeader, 12, b, color: AppColors.white);
    check('button', AppText.button, 13, b);
    check('chip', AppText.chip, 12, b);
    check('small', AppText.small, 11, n);
    check('kbd', AppText.kbd, 11, b, color: AppColors.muted);
    check('toast', AppText.toast, 13, n, color: AppColors.white);
    check('dialogTitle', AppText.dialogTitle, 16, b, color: AppColors.primary2);
    check(
      'dialogBody',
      AppText.dialogBody,
      13,
      n,
      color: AppColors.gridText,
      height: 1.5,
    );
    check('logo', AppText.logo, 10, n, color: AppColors.logoText);

    for (final style in AppText.all) {
      expect(style.fontWeight, anyOf(n, b));
    }
  });

  test('shape, spacing and size tokens hold the guide values', () {
    expect(AppRadii.button, 4);
    expect(AppRadii.header, 6);
    expect(AppRadii.card, 8);
    expect(AppRadii.pill, 999);
    expect(AppRadii.subItem, 5);
    expect(AppRadii.input, 3);
    expect(AppSpacing.values, [4, 8, 12, 14, 16]);

    expect(AppSizes.sidebarWidth, 230);
    expect(AppSizes.logo, 58);
    expect(AppSizes.subItemHeight, 35);
    expect(AppSizes.headerHeight, 44);
    expect(AppSizes.stepChipHeight, 26);
    expect(AppSizes.buttonHeight, 34);
    expect(AppSizes.buttonLargeHeight, 42);
    expect(AppSizes.pillHeight, 22);
    expect(AppSizes.gridHeaderHeight, 28);
    expect(AppSizes.gridFilterHeight, 30);
    expect(AppSizes.gridFilterInputHeight, 22);
    expect(AppSizes.gridRowHeight, 27);
    expect(AppSizes.dialogWidth, 460);
    expect(AppSizes.icon, 16);
    expect(AppSizes.iconBack, 14);
    expect(AppSizes.toastBottom, 18);
    expect(AppSizes.scrollbarThickness, 8);
    expect(AppSizes.windowMin, const Size(1000, 650));
    expect(AppSizes.windowInitial, const Size(1440, 900));

    expect(AppDurations.toastFade, const Duration(milliseconds: 200));
    expect(AppDurations.toastStay, const Duration(milliseconds: 2200));
    expect(AppDurations.loadingStep, const Duration(milliseconds: 750));

    expect(AppShadows.sidebar.single.offset, const Offset(0, 8));
    expect(AppShadows.sidebar.single.blurRadius, 16);
    expect(
      AppShadows.sidebar.single.color,
      Colors.black.withValues(alpha: 0.15),
    );
    expect(AppShadows.menu.single.offset, const Offset(0, 4));
    expect(AppShadows.menu.single.blurRadius, 12);
    expect(AppShadows.menu.single.color, Colors.black.withValues(alpha: 0.12));

    expect(AppFonts.family, 'Montserrat');
    expect(AppFonts.fallback, ['Arial']);
  });

  test('the icon tokens use the guide mapping', () {
    expect(AppIcons.file, Icons.description_outlined);
    expect(AppIcons.history, Icons.history);
    expect(AppIcons.users, Icons.group_outlined);
    expect(AppIcons.check, Icons.check);
    expect(AppIcons.warn, Icons.warning_amber_outlined);
    expect(AppIcons.xcircle, Icons.cancel_outlined);
    expect(AppIcons.pen, Icons.edit_outlined);
    expect(AppIcons.upload, Icons.file_upload_outlined);
    expect(AppIcons.back, Icons.arrow_back_ios_new);
    expect(AppIcons.lock, Icons.lock_outline);
    expect(AppIcons.search, Icons.search);
    expect(AppIcons.funnel, Icons.filter_alt_outlined);
    expect(AppIcons.up, Icons.keyboard_arrow_up);
    expect(AppIcons.down, Icons.keyboard_arrow_down);
    expect(AppIcons.open, Icons.open_in_new);
    expect(AppIcons.exit, Icons.logout);
  });

  test('every text-on-background pair the widgets use reads at 4.5:1 or '
      'more (disabled text is exempt, as in WCAG)', () {
    final pairs = <String, (Color, Color)>{
      'body on white': (AppColors.primary2, AppColors.white),
      'body on page': (AppColors.primary2, AppColors.pageBg),
      'grid text on zebra': (AppColors.gridText, AppColors.zebra),
      'header on primary': (AppColors.white, AppColors.primary),
      'selected row': (AppColors.white, AppColors.selectedRow),
      'gold on primary': (AppColors.gold, AppColors.primary),
      'muted on white': (AppColors.muted, AppColors.white),
      'link on chip blue': (AppColors.primary2, AppColors.chipBlue),
      'chip on strip': (AppColors.primary, AppColors.stripBlue),
      'ok pill': (AppColors.okText, AppColors.okBg),
      'warn pill': (AppColors.warnText, AppColors.warnRow),
      'err pill': (AppColors.errText, AppColors.errRow),
      'danger button': (AppColors.white, AppColors.errText),
      'work day': (AppColors.errText, AppColors.white),
      'review ok line': (AppColors.gridText, AppColors.okRow),
      'review ok current': (AppColors.gridText, AppColors.okCurrent),
      'review warn line': (AppColors.gridText, AppColors.warnRow),
      'review warn current': (AppColors.gridText, AppColors.warnCurrent),
      'review red line': (AppColors.gridText, AppColors.errRow),
      'review red current': (AppColors.gridText, AppColors.errCurrent),
      'review red cell': (AppColors.gridText, AppColors.errCell),
      'review done line': (AppColors.doneText, AppColors.doneRow),
      'review done current': (AppColors.doneText, AppColors.doneCurrent),
      'review muted on red': (AppColors.muted, AppColors.errRow),
      'review muted on warn': (AppColors.muted, AppColors.warnRow),
      'review footer': (AppColors.gridText, AppColors.footerBg),
    };
    for (final MapEntry(:key, value: (fg, bg)) in pairs.entries) {
      expect(_contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: key);
    }
  });
}
