import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Pill colours (DESIGN.md Step 7).
enum AppPillVariant {
  /// chipBlue with primary text.
  blue,

  /// okBg with okText.
  ok,

  /// warnRow with warnText.
  warn,

  /// errRow with errText.
  err,
}

/// A fully rounded 22 px label with an optional icon, used for file facts
/// and statuses.
final class AppPill extends StatelessWidget {
  /// Creates an [AppPill].
  const AppPill({
    required this.label,
    this.variant = AppPillVariant.blue,
    this.icon,
    super.key,
  });

  /// Text from `app_az.arb` (or data such as a file name).
  final String label;

  /// Colours.
  final AppPillVariant variant;

  /// Optional icon before the label.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (variant) {
      AppPillVariant.blue => (AppColors.chipBlue, AppColors.primary),
      AppPillVariant.ok => (AppColors.okBg, AppColors.okText),
      AppPillVariant.warn => (AppColors.warnRow, AppColors.warnText),
      AppPillVariant.err => (AppColors.errRow, AppColors.errText),
    };
    return Container(
      height: AppSizes.pillHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.pillPadH),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: AppSizes.pillIcon, color: fg),
            const SizedBox(width: AppSpacing.s4),
          ],
          Text(label, style: AppText.chip.copyWith(color: fg)),
        ],
      ),
    );
  }
}
