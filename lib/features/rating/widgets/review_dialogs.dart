import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_dialog.dart';

/// Asks before a decision (A-028): no reason is typed, the user only says
/// whether to continue. `Ləğv et` is focused; Esc, a tap outside or
/// `Ləğv et` answer no. Returns `true` only for an explicit yes.
Future<bool> askSure(BuildContext context, String body) async {
  final l10n = AppLocalizations.of(context);
  final yes = await showAppDialog<bool>(
    context: context,
    title: l10n.sureTitle,
    body: body,
    barrierDismissible: true,
    actionsBuilder: (dialog) => [
      AppButton(
        key: const ValueKey('sure-cancel'),
        label: l10n.actionCancel,
        variant: AppButtonVariant.outlined,
        autofocus: true,
        onPressed: () => Navigator.of(dialog).pop(false),
      ),
      AppButton(
        key: const ValueKey('sure-yes'),
        label: l10n.sureContinue,
        onPressed: () => Navigator.of(dialog).pop(true),
      ),
    ],
  );
  return yes ?? false;
}

/// Dialog A (DESIGN.md Step 9): allows a red row only on an explicit press
/// of the danger button. `Ləğv et` is focused; Esc does the same.
Future<bool> askAllowRed(
  BuildContext context, {
  required String name,
  required String expected,
  required String shown,
  required String diff,
}) async {
  final l10n = AppLocalizations.of(context);
  final yes = await showAppDialog<bool>(
    context: context,
    title: l10n.dialogAllowTitle,
    body: l10n.dialogAllowBody(name, expected, shown, diff),
    barrierDismissible: true,
    actionsBuilder: (dialog) => [
      AppButton(
        key: const ValueKey('allow-cancel'),
        label: l10n.actionCancel,
        variant: AppButtonVariant.outlined,
        autofocus: true,
        onPressed: () => Navigator.of(dialog).pop(false),
      ),
      AppButton(
        key: const ValueKey('allow-yes'),
        label: l10n.dialogAllowYes,
        variant: AppButtonVariant.danger,
        onPressed: () => Navigator.of(dialog).pop(true),
      ),
    ],
  );
  return yes ?? false;
}

/// Dialog B: lists the allowed red rows before "Bitir" goes on. `Geri
/// qayıt` is focused; Esc does the same.
Future<bool> askFinishWithAllowed(
  BuildContext context,
  List<String> lines,
) async {
  final l10n = AppLocalizations.of(context);
  final yes = await showAppDialog<bool>(
    context: context,
    title: l10n.dialogFinishTitle,
    body: [l10n.dialogFinishBody, ...lines].join('\n'),
    barrierDismissible: true,
    actionsBuilder: (dialog) => [
      AppButton(
        key: const ValueKey('finish-back'),
        label: l10n.dialogFinishBack,
        variant: AppButtonVariant.outlined,
        autofocus: true,
        onPressed: () => Navigator.of(dialog).pop(false),
      ),
      AppButton(
        key: const ValueKey('finish-continue'),
        label: l10n.dialogFinishContinue,
        variant: AppButtonVariant.danger,
        onPressed: () => Navigator.of(dialog).pop(true),
      ),
    ],
  );
  return yes ?? false;
}
