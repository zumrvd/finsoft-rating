import 'package:flutter/foundation.dart';

import '../../application/ports/app_failure.dart';
import '../../application/use_cases/import_day.dart';

/// The Rating page states (blueprint Interface section). S22 drives
/// `idle`, `checking`, the two intake questions (date, column mapping) and
/// `failed`, and hands checked days over as `blocked`, `needsConfirmation`
/// or `ready` for S23–S24. `exporting` and `done` arrive in S25–S26.
@immutable
sealed class RatingState {
  const RatingState();
}

/// A note shown on the idle view.
enum RatingNotice {
  /// The drop held no file, several files, or a folder.
  dropInvalid,
}

/// Waiting for a file.
final class RatingIdle extends RatingState {
  /// Creates a [RatingIdle].
  const RatingIdle({this.notice});

  /// Optional note about the last drop.
  final RatingNotice? notice;
}

/// A file is being copied, checked and read.
final class RatingChecking extends RatingState {
  /// Creates a [RatingChecking].
  const RatingChecking({required this.fileName});

  /// Name of the file (shown on screen only, never logged).
  final String fileName;
}

/// The file was refused.
final class RatingFailed extends RatingState {
  /// Creates a [RatingFailed].
  const RatingFailed({required this.fileName, required this.failure});

  /// Name of the refused file.
  final String fileName;

  /// Why (localized by `failureMessage`).
  final AppFailure failure;
}

/// The file holds several dates; the user picks one.
final class RatingNeedsDate extends RatingState {
  /// Creates a [RatingNeedsDate].
  const RatingNeedsDate({required this.fileName, required this.pending});

  /// Name of the file.
  final String fileName;

  /// The reading waiting for a date.
  final ImportNeedsDateSelection pending;
}

/// The layout was not recognized; the user maps the columns.
final class RatingLayoutUnrecognized extends RatingState {
  /// Creates a [RatingLayoutUnrecognized].
  const RatingLayoutUnrecognized({
    required this.fileName,
    required this.layout,
  });

  /// Name of the file.
  final String fileName;

  /// Found versus expected headers.
  final ImportUnrecognizedLayout layout;
}

/// A checked day, in one of three stages.
sealed class RatingChecked extends RatingState {
  const RatingChecked({required this.fileName, required this.checked});

  /// The state for [checked]'s stage.
  factory RatingChecked.of(String fileName, ImportChecked checked) =>
      switch (checked.stage) {
        ImportStage.blocked => RatingBlocked(
          fileName: fileName,
          checked: checked,
        ),
        ImportStage.needsConfirmation => RatingNeedsConfirmation(
          fileName: fileName,
          checked: checked,
        ),
        ImportStage.ready => RatingReady(fileName: fileName, checked: checked),
      };

  /// Name of the file.
  final String fileName;

  /// The core result and saved draft.
  final ImportChecked checked;
}

/// At least one blocking issue (S23 shows and resolves them).
final class RatingBlocked extends RatingChecked {
  /// Creates a [RatingBlocked].
  const RatingBlocked({required super.fileName, required super.checked});
}

/// Waiting for confirmations (S23).
final class RatingNeedsConfirmation extends RatingChecked {
  /// Creates a [RatingNeedsConfirmation].
  const RatingNeedsConfirmation({
    required super.fileName,
    required super.checked,
  });
}

/// Every check passed (S24 shows the preview and control summary).
final class RatingReady extends RatingChecked {
  /// Creates a [RatingReady].
  const RatingReady({required super.fileName, required super.checked});
}

/// An unexpected error during an import, kept as its type name only.
final class UnexpectedImportFailure extends AppFailure {
  /// Creates an [UnexpectedImportFailure].
  const UnexpectedImportFailure(String typeName) : super(detailCode: typeName);
}
