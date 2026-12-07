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

/// The `Bitir` dialog: the control summary ([summary]) before the review
/// is finished (S24). With allowed red rows it is dialog B: their lines
/// come first and the go-on button is the danger one. `Geri qayıt` is
/// focused; Esc does the same.
Future<bool> askFinish(
  BuildContext context, {
  required List<String> allowedLines,
  required Widget summary,
}) async {
  final l10n = AppLocalizations.of(context);
  final allowed = allowedLines.isNotEmpty;
  final yes = await showAppDialog<bool>(
    context: context,
    title: allowed ? l10n.dialogFinishTitle : l10n.summaryTitle,
    body: allowed
        ? [l10n.dialogFinishBody, ...allowedLines].join('\n')
        : l10n.summaryIntro,
    content: summary,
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
        label: allowed ? l10n.dialogFinishContinue : l10n.summaryConfirm,
        variant: allowed ? AppButtonVariant.danger : AppButtonVariant.primary,
        onPressed: () => Navigator.of(dialog).pop(true),
      ),
    ],
  );
  return yes ?? false;
}

/// The corrected-version question (S24, A-028): the date already has a
/// final run, which stays untouched. `İmtina et` is focused; Esc, a tap
/// outside or `İmtina et` answer no.
Future<bool> askCorrection(
  BuildContext context, {
  required String date,
  required int version,
  required int next,
}) async {
  final l10n = AppLocalizations.of(context);
  final yes = await showAppDialog<bool>(
    context: context,
    title: l10n.correctionTitle,
    body: l10n.correctionBody(date, version, next),
    barrierDismissible: true,
    actionsBuilder: (dialog) => [
      AppButton(
        key: const ValueKey('correction-cancel'),
        label: l10n.correctionCancel,
        variant: AppButtonVariant.outlined,
        autofocus: true,
        onPressed: () => Navigator.of(dialog).pop(false),
      ),
      AppButton(
        key: const ValueKey('correction-yes'),
        label: l10n.correctionCreate(next),
        onPressed: () => Navigator.of(dialog).pop(true),
      ),
    ],
  );
  return yes ?? false;
}
