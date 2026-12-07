import 'dart:math' as math;

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rating_core/rating_core.dart';

import '../../../app/providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_pill.dart';
import '../rating_controller.dart';
import '../rating_state.dart';

/// The drop stage (DESIGN.md Step 8): a dashed, striped drop zone with the
/// "Fayl seç" button, and the latest finalized run below it.
final class DropIntakeView extends ConsumerStatefulWidget {
  /// Creates a [DropIntakeView].
  const DropIntakeView({required this.notice, super.key});

  /// Key of the drop zone box.
  static const Key zoneKey = ValueKey('drop-zone');

  /// Note about the last drop, if any.
  final RatingNotice? notice;

  @override
  ConsumerState<DropIntakeView> createState() => _DropIntakeViewState();
}

final class _DropIntakeViewState extends ConsumerState<DropIntakeView> {
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(ratingControllerProvider.notifier);
    final latest = ref.watch(latestFinalRunProvider);
    final Widget? latestLine = switch (latest) {
      AsyncData(value: Ok(value: final run?)) => Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.s8,
        children: [
          Text(l10n.ratingLastWork(run.runDate.toIsoString())),
          AppPill(
            label: l10n.statusApproved,
            variant: AppPillVariant.ok,
            icon: AppIcons.check,
          ),
        ],
      ),
      AsyncData(value: Ok(value: null)) => Text(l10n.ratingNoFinalYet),
      _ => null,
    };
    final zone = DropTarget(
      onDragEntered: (_) => setState(() => _dragging = true),
      onDragExited: (_) => setState(() => _dragging = false),
      onDragDone: (details) {
        setState(() => _dragging = false);
        // A folder makes the whole drop invalid (empty list).
        final files = details.files;
        final paths = [
          for (final f in files)
            if (f is! DropItemDirectory) f.path,
        ];
        controller.filesDropped(
          paths.length == files.length ? paths : const [],
        );
      },
      child: DecoratedBox(
        // The 3 px outline while dragging sits outside the dashed border.
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(
            AppSizes.dropRadius + AppSizes.dropDragOutline,
          ),
          border: Border.all(
            color: _dragging ? AppColors.primary : AppColors.none,
            width: AppSizes.dropDragOutline,
          ),
        ),
        child: CustomPaint(
          key: DropIntakeView.zoneKey,
          painter: const DropZonePainter(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.dropMinHeight,
              minWidth: double.infinity,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: AppSizes.dropGap,
                children: [
                  Container(
                    width: AppSizes.dropCircle,
                    height: AppSizes.dropCircle,
                    decoration: const BoxDecoration(
                      color: AppColors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      AppIcons.upload,
                      size: AppSizes.dropIcon,
                      color: AppColors.primary,
                    ),
                  ),
                  Text(
                    l10n.ratingDropHint,
                    style: AppText.dropTitle,
                    textAlign: TextAlign.center,
                  ),
                  Text(l10n.ratingOr, style: AppText.muted12),
                  AppButton(
                    label: l10n.ratingPickFile,
                    onPressed: controller.pickFile,
                    autofocus: true,
                  ),
                  Text(
                    l10n.ratingFormatHint,
                    style: AppText.muted12,
                    textAlign: TextAlign.center,
                  ),
                  if (widget.notice == RatingNotice.dropInvalid)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: AppSpacing.s8,
                      children: [
                        const Icon(AppIcons.warn, color: AppColors.errText),
                        Flexible(
                          child: Text(
                            l10n.ratingDropInvalid,
                            style: const TextStyle(color: AppColors.errText),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.dropMaxWidth),
        child: Padding(
          padding: const EdgeInsets.only(top: AppSizes.dropTopMargin),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              zone,
              if (latestLine != null) ...[
                const SizedBox(height: AppSpacing.s12),
                latestLine,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Draws the drop zone: 135° stripes (chipBlue and #F3F6FD, 14 px each)
/// inside a 2 px dashed primary border with radius 12.
final class DropZonePainter extends CustomPainter {
  /// Creates a [DropZonePainter].
  const DropZonePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(AppSizes.dropRadius),
    );
    canvas
      ..save()
      ..clipRRect(rrect)
      ..drawRect(Offset.zero & size, Paint()..color = AppColors.stripeLight);
    final stripe = Paint()
      ..color = AppColors.chipBlue
      ..strokeWidth = AppSizes.dropStripe;
    // Lines from bottom-left to top-right run at 135° in screen terms. Two
    // stripes measured across the lines are 28 px, so along x it is √2 more.
    const step = AppSizes.dropStripe * 2 * math.sqrt2;
    for (var x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        stripe,
      );
    }
    canvas.restore();

    final border = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSizes.dropBorder;
    final path = Path()..addRRect(rrect.deflate(AppSizes.dropBorder / 2));
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(
          metric.extractPath(distance, distance + AppSizes.dropDash),
          border,
        );
        distance += AppSizes.dropDash * 2;
      }
    }
  }

  @override
  bool shouldRepaint(DropZonePainter oldDelegate) => false;
}
