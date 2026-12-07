import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// The white 44 px bar above the content that names the page.
final class HeaderBar extends StatelessWidget {
  /// Creates a [HeaderBar] showing [title].
  const HeaderBar({required this.title, super.key});

  /// "Gündəlik reytinq · {page}" from `app_az.arb`.
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSizes.headerHeight,
      padding: const EdgeInsets.only(left: AppSpacing.s16),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadii.header),
      ),
      child: Semantics(
        header: true,
        child: Text(title, style: AppText.pageTitle),
      ),
    );
  }
}
