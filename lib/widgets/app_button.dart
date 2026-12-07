import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Button looks (DESIGN.md Step 7). A button without a callback is drawn
/// disabled whatever its variant.
enum AppButtonVariant {
  /// Primary background, white text.
  primary,

  /// White, 1 px primary border, primary text.
  outlined,

  /// White, 2 px primary border, primary text.
  outlinedStrong,

  /// errText background, white text (dialogs only).
  danger,

  /// White, 1 px errText border, errText text (the review's "İcazə ver").
  outlinedDanger,
}

/// The guide's button: 34 px high (42 px and full width when [large]),
/// radius 4, bold 13 px label with an optional 16 px icon 6 px before it.
/// Built on [TextButton] so keyboard focus, semantics and the disabled
/// state behave like any Material button.
final class AppButton extends StatelessWidget {
  /// Creates an [AppButton]; a null [onPressed] disables it.
  const AppButton({
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.large = false,
    this.autofocus = false,
    this.trailingIcon,
    this.height,
    this.paddingH = AppSizes.buttonPadH,
    super.key,
  });

  /// Text from `app_az.arb`.
  final String label;

  /// Tap action; null disables the button.
  final VoidCallback? onPressed;

  /// Look.
  final AppButtonVariant variant;

  /// Optional leading icon.
  final IconData? icon;

  /// Large: 42 px high and full width.
  final bool large;

  /// Takes keyboard focus when first shown.
  final bool autofocus;

  /// Optional icon after the label (the review's Enter mark).
  final IconData? trailingIcon;

  /// Height other than the default or large one ("Bitir": 38).
  final double? height;

  /// Horizontal padding ("Bitir": 20).
  final double paddingH;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, side) = onPressed == null
        ? (
            AppColors.disabledBg,
            AppColors.disabledText,
            const BorderSide(color: AppColors.disabledBorder),
          )
        : switch (variant) {
            AppButtonVariant.primary => (
              AppColors.primary,
              AppColors.white,
              BorderSide.none,
            ),
            AppButtonVariant.outlined => (
              AppColors.white,
              AppColors.primary,
              const BorderSide(color: AppColors.primary),
            ),
            AppButtonVariant.outlinedStrong => (
              AppColors.white,
              AppColors.primary,
              const BorderSide(color: AppColors.primary, width: 2),
            ),
            AppButtonVariant.danger => (
              AppColors.errText,
              AppColors.white,
              BorderSide.none,
            ),
            AppButtonVariant.outlinedDanger => (
              AppColors.white,
              AppColors.errText,
              const BorderSide(color: AppColors.errText),
            ),
          };
    final height =
        this.height ??
        (large ? AppSizes.buttonLargeHeight : AppSizes.buttonHeight);
    final button = TextButton(
      onPressed: onPressed,
      autofocus: autofocus,
      style: ButtonStyle(
        backgroundColor: WidgetStatePropertyAll(bg),
        foregroundColor: WidgetStatePropertyAll(fg),
        overlayColor: const WidgetStatePropertyAll(AppColors.none),
        elevation: const WidgetStatePropertyAll(0),
        padding: WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: paddingH),
        ),
        minimumSize: WidgetStatePropertyAll(Size(0, height)),
        fixedSize: WidgetStatePropertyAll(Size.fromHeight(height)),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
        textStyle: const WidgetStatePropertyAll(AppText.button),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.button),
            side: side,
          ),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: AppSizes.icon, color: fg),
            const SizedBox(width: AppSizes.buttonIconGap),
          ],
          Flexible(
            child: Text(
              label,
              style: AppText.button.copyWith(color: fg),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          if (trailingIcon != null) ...[
            const SizedBox(width: AppSizes.buttonIconGap),
            Icon(trailingIcon, size: AppSizes.icon, color: fg),
          ],
        ],
      ),
    );
    return large
        ? SizedBox(width: double.infinity, height: height, child: button)
        : SizedBox(height: height, child: button);
  }
}
