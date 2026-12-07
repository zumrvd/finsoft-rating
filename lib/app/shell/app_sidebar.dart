import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_toast.dart';
import '../providers.dart';

/// [day] as DD-MM-YYYY, the sidebar's work-day format (DESIGN.md Step 6).
String workDayText(DateTime day) =>
    '${_two(day.day)}-${_two(day.month)}-${day.year.toString().padLeft(4, '0')}';

String _two(int n) => n.toString().padLeft(2, '0');

/// The pages in sidebar order (DESIGN.md: Bugün, Tarixçə, İşçilər).
const List<AppPage> sidebarOrder = [
  AppPage.rating,
  AppPage.history,
  AppPage.employees,
];

/// The navigation label of [page] (also used in the header title).
String pageLabel(AppLocalizations l10n, AppPage page) => switch (page) {
  AppPage.rating => l10n.navRating,
  AppPage.history => l10n.navHistory,
  AppPage.employees => l10n.navEmployees,
};

IconData _pageIcon(AppPage page) => switch (page) {
  AppPage.rating => AppIcons.file,
  AppPage.history => AppIcons.history,
  AppPage.employees => AppIcons.users,
};

/// The 230 px primary sidebar: logo slot, user card, the "Gündəlik
/// reytinq" group with the three pages, and "Çıxış" at the bottom.
final class AppSidebar extends ConsumerWidget {
  /// Creates the [AppSidebar].
  const AppSidebar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final selected = ref.watch(selectedPageProvider);
    final today = ref.watch(clockProvider).nowUtc().toLocal();
    return SizedBox(
      width: AppSizes.sidebarWidth,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.primary,
          boxShadow: AppShadows.sidebar,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              vertical: AppSizes.sidebarPadV,
              horizontal: AppSpacing.s8,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - 2 * AppSizes.sidebarPadV,
              ),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSizes.sidebarGap,
                  children: [
                    _Logo(text: l10n.shellLogo),
                    _UserCard(workDay: l10n.shellWorkDay(workDayText(today))),
                    Padding(
                      padding: AppSizes.sidebarRowPadding,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.shellGroup,
                              style: AppText.sidebarTop.copyWith(
                                color: AppColors.gold,
                              ),
                            ),
                          ),
                          const Icon(AppIcons.down, color: AppColors.gold),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(AppSizes.subListPadding),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(AppRadii.card),
                      ),
                      child: Column(
                        spacing: AppSizes.subListGap,
                        children: [
                          for (final page in sidebarOrder)
                            SidebarItem(
                              label: pageLabel(l10n, page),
                              icon: _pageIcon(page),
                              active: page == selected,
                              onTap: () => ref
                                  .read(selectedPageProvider.notifier)
                                  .select(page),
                            ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    _Pressable(
                      onTap: () => ref
                          .read(toastProvider.notifier)
                          .show(l10n.shellExitLocked),
                      focusColor: AppColors.white,
                      radius: AppRadii.subItem,
                      child: Padding(
                        padding: AppSizes.sidebarRowPadding,
                        child: Row(
                          spacing: AppSpacing.s8,
                          children: [
                            const Icon(AppIcons.exit, color: AppColors.white),
                            Text(l10n.shellExit, style: AppText.sidebarTop),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _Logo extends StatelessWidget {
  const _Logo({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSizes.sidebarGap),
    child: Center(
      child: Container(
        width: AppSizes.logo,
        height: AppSizes.logo,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: AppColors.logoBorder,
            width: AppSizes.logoBorder,
          ),
        ),
        child: Text(text, style: AppText.logo),
      ),
    ),
  );
}

final class _UserCard extends StatelessWidget {
  const _UserCard({required this.workDay});

  final String workDay;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: AppSizes.userCardPadding,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: Column(
        children: [
          Text(
            l10n.shellUserName,
            style: AppText.userName,
            textAlign: TextAlign.center,
          ),
          Text(
            l10n.shellUserRole,
            style: AppText.userRole,
            textAlign: TextAlign.center,
          ),
          Text(workDay, style: AppText.workDay, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

/// One page link in the sidebar sub-list: 35 px high, text at 40 px with
/// its icon at 14 px; the active one is chip blue and bold.
final class SidebarItem extends StatelessWidget {
  /// Creates a [SidebarItem].
  const SidebarItem({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
    super.key,
  });

  /// Navigation label from `app_az.arb`.
  final String label;

  /// Page icon.
  final IconData icon;

  /// Whether this is the page on screen.
  final bool active;

  /// Opens the page.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: active,
      child: _Pressable(
        onTap: onTap,
        focusColor: AppColors.primary,
        radius: AppRadii.subItem,
        child: Container(
          height: AppSizes.subItemHeight,
          decoration: BoxDecoration(
            color: active ? AppColors.chipBlue : AppColors.white,
            borderRadius: BorderRadius.circular(AppRadii.subItem),
          ),
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              const SizedBox.expand(),
              Positioned(
                left: AppSizes.subItemIconLeft,
                child: Icon(icon, color: AppColors.primary2),
              ),
              Padding(
                padding: const EdgeInsets.only(
                  left: AppSizes.subItemPadLeft,
                  right: AppSizes.subItemPadRight,
                ),
                child: Text(
                  label,
                  style: AppText.sidebarLink.copyWith(
                    fontWeight: active ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mouse and keyboard activation for a sidebar row: a click, or Enter or
/// Space while it has focus (Tab moves focus). The focused row gets a 1 px
/// outline in [focusColor], so keyboard users see where they are.
final class _Pressable extends StatefulWidget {
  const _Pressable({
    required this.onTap,
    required this.focusColor,
    required this.radius,
    required this.child,
  });

  final VoidCallback onTap;
  final Color focusColor;
  final double radius;
  final Widget child;

  @override
  State<_Pressable> createState() => _PressableState();
}

final class _PressableState extends State<_Pressable> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.radius),
              border: Border.all(
                color: _focused ? widget.focusColor : AppColors.none,
              ),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
