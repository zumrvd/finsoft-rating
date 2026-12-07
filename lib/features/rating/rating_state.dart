import 'package:flutter/foundation.dart';

import '../../application/ports/app_failure.dart';
import '../../application/review/review_session.dart';
import '../../application/use_cases/confirm_and_export.dart';
import '../../application/use_cases/import_day.dart';

/// The Rating page states, mapped to the guide's Bugün stages (DESIGN.md
/// Step 8): drop = `idle`, `checking` (reading), `failed` and the two
/// intake questions (date, column mapping); preview = [RatingPreview];
/// loading = [RatingLoading]; result = [RatingChecked] (with the review
/// screen "Sürətli yoxlama" when `reviewOpen`). `exporting` and `done` arrive in
/// S25–S26.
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

/// "Bu düzgün fayldır?": the rows as read, before any check or save.
final class RatingPreview extends RatingState {
  /// Creates a [RatingPreview].
  const RatingPreview({required this.fileName, required this.preview});

  /// Name of the file.
  final String fileName;

  /// The reading waiting for the user's confirmation.
  final ImportPreview preview;
}

/// The three check steps are running; [step] is the active one (0–2).
final class RatingLoading extends RatingState {
  /// Creates a [RatingLoading].
  const RatingLoading({
    required this.fileName,
    required this.preview,
    required this.step,
  });

  /// Name of the file.
  final String fileName;

  /// The reading being checked.
  final ImportPreview preview;

  /// Index of the active step in `ImportCheckStep.values`.
  final int step;
}

/// A checked day (the result stage), in one of three stages.
sealed class RatingChecked extends RatingState {
  const RatingChecked({
    required this.fileName,
    required this.checked,
    required this.outputBaseName,
    required this.reviewOpen,
    required this.review,
    this.output = const OutputState(),
  });

  /// The state for [checked]'s stage. A ready day gets a fresh review
  /// session unless [review] is given.
  factory RatingChecked.of(
    String fileName,
    ImportChecked checked, {
    required String outputBaseName,
    bool reviewOpen = false,
    ReviewSession? review,
    OutputState output = const OutputState(),
  }) {
    final session =
        review ??
        switch (checked.reviewModel) {
          final model? => ReviewSession.start(model),
          null => null,
        };
    return switch (checked.stage) {
      ImportStage.blocked => RatingBlocked(
        fileName: fileName,
        checked: checked,
        outputBaseName: outputBaseName,
        reviewOpen: reviewOpen,
        review: null,
        output: output,
      ),
      ImportStage.needsConfirmation => RatingNeedsConfirmation(
        fileName: fileName,
        checked: checked,
        outputBaseName: outputBaseName,
        reviewOpen: reviewOpen,
        review: null,
        output: output,
      ),
      ImportStage.ready => RatingReady(
        fileName: fileName,
        checked: checked,
        outputBaseName: outputBaseName,
        reviewOpen: reviewOpen,
        review: session,
        output: output,
      ),
    };
  }

  /// Name of the file.
  final String fileName;

  /// The core result and saved draft.
  final ImportChecked checked;

  /// Output file name without `.xlsx` (used by the export, S25).
  final String outputBaseName;

  /// Whether the review screen ("Sürətli yoxlama") is open.
  final bool reviewOpen;

  /// The two-file review of a ready day; `null` while issues remain (the
  /// review then lists them first).
  final ReviewSession? review;

  /// The draft output file and its approval (S25).
  final OutputState output;

  /// A copy with fields replaced. A new [checked] starts a new review and
  /// a new output (the controller rewrites the draft file).
  RatingChecked copyWith({
    ImportChecked? checked,
    String? outputBaseName,
    bool? reviewOpen,
    ReviewSession? review,
    OutputState? output,
  }) => RatingChecked.of(
    fileName,
    checked ?? this.checked,
    outputBaseName: outputBaseName ?? this.outputBaseName,
    reviewOpen: reviewOpen ?? this.reviewOpen,
    review: review ?? (checked == null ? this.review : null),
    output: output ?? (checked == null ? this.output : const OutputState()),
  );
}

/// The draft output file of a checked day (A-024) and its approval.
@immutable
final class OutputState {
  /// Creates an [OutputState].
  const OutputState({
    this.file,
    this.writing = false,
    this.writeFailure,
    this.approving = false,
    this.approvalFailure,
    this.archived,
    this.done,
  });

  /// The written draft file (or the approved file).
  final DraftFile? file;

  /// The draft file is being written.
  final bool writing;

  /// Why the draft file could not be written (retry offered).
  final AppFailure? writeFailure;

  /// The approval is running (the button is locked: no double export).
  final bool approving;

  /// Why the last approval stopped (the run is still a draft).
  final AppFailure? approvalFailure;

  /// Archive copies of a failed approval, reused by the retry.
  final ArchivedFiles? archived;

  /// The finished approval: the run is final.
  final ApprovalDone? done;
}

/// At least one blocking issue (the review lists and resolves them).
final class RatingBlocked extends RatingChecked {
  /// Creates a [RatingBlocked].
  const RatingBlocked({
    required super.fileName,
    required super.checked,
    required super.outputBaseName,
    required super.reviewOpen,
    required super.review,
    super.output,
  });
}

/// Waiting for confirmations (the review lists them).
final class RatingNeedsConfirmation extends RatingChecked {
  /// Creates a [RatingNeedsConfirmation].
  const RatingNeedsConfirmation({
    required super.fileName,
    required super.checked,
    required super.outputBaseName,
    required super.reviewOpen,
    required super.review,
    super.output,
  });
}

/// Every check passed; the two-file review runs on [review].
final class RatingReady extends RatingChecked {
  /// Creates a [RatingReady].
  const RatingReady({
    required super.fileName,
    required super.checked,
    required super.outputBaseName,
    required super.reviewOpen,
    required super.review,
    super.output,
  });
}

/// An unexpected error during an import, kept as its type name only.
final class UnexpectedImportFailure extends AppFailure {
  /// Creates an [UnexpectedImportFailure].
  const UnexpectedImportFailure(String typeName) : super(detailCode: typeName);
}
