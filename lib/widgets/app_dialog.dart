import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Shows the guide's dialog (DESIGN.md Step 7) over a 40% black barrier and
/// returns what an action pops. [actionsBuilder] gets the dialog's own
/// context, so actions can call `Navigator.of(context).pop(value)`.
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required String title,
  required String body,
  required List<Widget> Function(BuildContext context) actionsBuilder,
  bool barrierDismissible = false,
  Widget? content,
}) => showDialog<T>(
  context: context,
  barrierColor: AppColors.barrier,
  barrierDismissible: barrierDismissible,
  builder: (context) => Center(
    child: AppDialog(
      title: title,
      body: body,
      content: content,
      actions: actionsBuilder(context),
    ),
  ),
);

/// White 460 px card, radius 8, padding 20: a bold title, the body, and
/// right-aligned actions 8 px apart, 16 px below the body.
final class AppDialog extends StatelessWidget {
  /// Creates an [AppDialog].
  const AppDialog({
    required this.title,
    required this.body,
    required this.actions,
    this.content,
    super.key,
  });

  /// Title from `app_az.arb`.
  final String title;

  /// Body from `app_az.arb`.
  final String body;

  /// Usually [AppButton]s.
  final List<Widget> actions;

  /// Optional widget under the body (scrolls when tall).
  final Widget? content;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Container(
        width: AppSizes.dialogWidth,
        padding: const EdgeInsets.all(AppSizes.dialogPadding),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: AppText.dialogTitle),
            ),
            const SizedBox(height: AppSpacing.s8),
            Text(body, style: AppText.dialogBody),
            if (content case final extra?) ...[
              const SizedBox(height: AppSpacing.s12),
              Flexible(child: SingleChildScrollView(child: extra)),
            ],
            const SizedBox(height: AppSpacing.s16),
            // Wraps when long labels do not fit on one line.
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: actions,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
