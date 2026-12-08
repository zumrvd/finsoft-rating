import 'package:rating_core/rating_core.dart';

import 'app_failure.dart';

/// Why a share or open action did not start.
enum ShareFailureCode {
  /// The program (Excel, PowerShell, Explorer, the mail app) could not be
  /// started.
  launchFailed,

  /// The program started but reported an error (for example, Excel is not
  /// installed or the file is gone).
  actionFailed,
}

/// Typed failure of [ShareActions].
final class ShareFailure extends AppFailure {
  /// Creates a [ShareFailure].
  const ShareFailure({required this.code, super.detailCode, super.cause});

  /// Failure category.
  final ShareFailureCode code;

  @override
  String toString() =>
      'ShareFailure(code: ${code.name}, detailCode: $detailCode)';
}

/// User-started actions on the result file (DESIGN §9, A-005, A-025).
/// Nothing is ever sent automatically: each action only opens a local
/// program or fills the local clipboard.
abstract interface class ShareActions {
  /// Opens [path] in Excel read-only.
  Future<Result<void, ShareFailure>> openReadOnly(String path);

  /// Opens [path] with its default program (Excel) for editing.
  Future<Result<void, ShareFailure>> openForEdit(String path);

  /// Opens the folder of [path] in Explorer with the file selected.
  Future<Result<void, ShareFailure>> revealInFolder(String path);

  /// Puts the file [path] (not its text) on the clipboard, so it can be
  /// pasted into WhatsApp or an e-mail.
  Future<Result<void, ShareFailure>> copyFileToClipboard(String path);

  /// Opens a new e-mail draft in the default mail program with [subject]
  /// and [body]; the user adds recipients and sends it.
  Future<Result<void, ShareFailure>> openEmailDraft({
    required String subject,
    required String body,
  });
}
