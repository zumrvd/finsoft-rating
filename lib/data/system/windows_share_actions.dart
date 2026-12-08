import 'dart:convert';
import 'dart:io';

import 'package:rating_core/rating_core.dart';

import '../../application/ports/share_actions.dart';

/// Starts a program with a literal argument list (never a shell string).
typedef ProcessRunner =
    Future<ProcessResult> Function(String executable, List<String> arguments);

Future<ProcessResult> _run(String executable, List<String> arguments) =>
    Process.run(executable, arguments);

/// [ShareActions] on Windows without extra packages: Explorer for the
/// folder, and Windows PowerShell for Excel, the file clipboard and the
/// mail draft. Every PowerShell script is sent as `-EncodedCommand`, and a
/// path is embedded only as a single-quoted literal with its quotes
/// doubled, so no character of a path can change the command.
final class WindowsShareActions implements ShareActions {
  /// Creates a [WindowsShareActions]; [runner] is replaceable for tests.
  const WindowsShareActions({ProcessRunner runner = _run})
    // A named parameter cannot be private, so no initializing formal here.
    // ignore: prefer_initializing_formals
    : _runner = runner;

  final ProcessRunner _runner;

  @override
  Future<Result<void, ShareFailure>> openReadOnly(String path) => _ps(
    "Start-Process -FilePath 'excel.exe' -ArgumentList "
    "@('/r', ${_quote('"$path"')}) -ErrorAction Stop",
  );

  @override
  Future<Result<void, ShareFailure>> openForEdit(String path) =>
      _ps('Start-Process -FilePath ${_quote(path)} -ErrorAction Stop');

  @override
  Future<Result<void, ShareFailure>> copyFileToClipboard(String path) =>
      _ps('Set-Clipboard -LiteralPath ${_quote(path)} -ErrorAction Stop');

  @override
  Future<Result<void, ShareFailure>> openEmailDraft({
    required String subject,
    required String body,
  }) {
    // mailto wants %20 for spaces, not the form encoding's '+'.
    final link =
        'mailto:?subject=${Uri.encodeComponent(subject)}'
        '&body=${Uri.encodeComponent(body)}';
    return _ps('Start-Process -FilePath ${_quote(link)} -ErrorAction Stop');
  }

  @override
  Future<Result<void, ShareFailure>> revealInFolder(String path) async {
    try {
      // Explorer's exit code is 1 even when it opened the folder, so only
      // a failure to start counts.
      await _runner('explorer.exe', ['/select,', path]);
      return const Ok(null);
    } on Object catch (e) {
      return Err(
        ShareFailure(
          code: ShareFailureCode.launchFailed,
          detailCode: 'explorer',
          cause: e,
        ),
      );
    }
  }

  Future<Result<void, ShareFailure>> _ps(String script) async {
    final ProcessResult result;
    try {
      result = await _runner('powershell.exe', [
        '-NoProfile',
        '-NonInteractive',
        '-ExecutionPolicy',
        'Bypass',
        '-EncodedCommand',
        _encode(script),
      ]);
    } on Object catch (e) {
      return Err(
        ShareFailure(
          code: ShareFailureCode.launchFailed,
          detailCode: 'powershell',
          cause: e,
        ),
      );
    }
    if (result.exitCode != 0) {
      return Err(
        ShareFailure(
          code: ShareFailureCode.actionFailed,
          detailCode: 'exit_${result.exitCode}',
        ),
      );
    }
    return const Ok(null);
  }

  /// A PowerShell single-quoted literal. PowerShell also treats the
  /// typographic single quotes as quotes, so every form is doubled.
  static String _quote(String text) =>
      "'${text.replaceAllMapped(RegExp("['‘’‚‛]"), (m) => '${m[0]}${m[0]}')}'";

  /// `-EncodedCommand` takes Base64 of the UTF-16LE script.
  static String _encode(String script) {
    final bytes = <int>[];
    for (final unit in script.codeUnits) {
      bytes
        ..add(unit & 0xFF)
        ..add(unit >> 8);
    }
    return base64.encode(bytes);
  }
}
