import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../application/history/correction_target.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/app_button.dart';
import '../rating_controller.dart';

/// The blue line on Bugün while a corrected version started on Tarixçə is
/// open (S30): which date and version, that only that date's file is
/// taken, and that the final run stays as it is.
final class CorrectionBanner extends ConsumerWidget {
  /// Creates a [CorrectionBanner] for [target].
  const CorrectionBanner({required this.target, super.key});

  /// Key of the banner.
  static const Key bannerKey = ValueKey('correction-banner');

  /// Key of "Düzəliş rejimindən çıx".
  static const Key cancelKey = ValueKey('correction-cancel');

  /// The run being corrected.
  final CorrectionTarget target;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Container(
      key: bannerKey,
      padding: AppSizes.employeesInfoPadding,
      decoration: BoxDecoration(
        color: AppColors.chipBlue,
        borderRadius: BorderRadius.circular(AppRadii.header),
      ),
      child: Row(
        spacing: AppSpacing.s8,
        children: [
          const Icon(
            AppIcons.info,
            size: AppSizes.icon,
            color: AppColors.primary,
          ),
          Expanded(
            child: Text(
              l10n.correctionBanner(
                target.runDate.toIsoString(),
                target.versionNo,
                target.nextVersion,
              ),
              style: AppText.infoLine,
            ),
          ),
          AppButton(
            key: cancelKey,
            label: l10n.correctionBannerCancel,
            variant: AppButtonVariant.outlined,
            onPressed: () =>
                ref.read(ratingControllerProvider.notifier).cancelCorrection(),
          ),
        ],
      ),
    );
  }
}
