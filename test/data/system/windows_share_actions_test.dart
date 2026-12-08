import 'dart:convert';
import 'dart:io';

import 'package:finsoft_rating/application/ports/share_actions.dart';
import 'package:finsoft_rating/data/system/windows_share_actions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';

/// Records every program start instead of running it.
final class _Runner {
  _Runner({this.exitCode = 0, this.throws = false});

  final int exitCode;
  final bool throws;
  final List<(String, List<String>)> calls = [];

  Future<ProcessResult> call(String exe, List<String> args) async {
    calls.add((exe, args));
    if (throws) throw const ProcessException('x', [], 'missing');
    return ProcessResult(1, exitCode, '', '');
  }

  /// The PowerShell script of call [i], decoded from -EncodedCommand.
  String script(int i) {
    final (exe, args) = calls[i];
    expect(exe, 'powershell.exe');
    expect(args.sublist(0, 4), [
      '-NoProfile',
      '-NonInteractive',
      '-ExecutionPolicy',
      'Bypass',
    ]);
    expect(args[4], '-EncodedCommand');
    expect(args, hasLength(6));
    final bytes = base64.decode(args[5]);
    final units = [
      for (var k = 0; k < bytes.length; k += 2) bytes[k] | (bytes[k + 1] << 8),
    ];
    return String.fromCharCodes(units);
  }
}

const _path =
    r'C:\Users\Test\AppData\Local\FinSoftRating\export\Reytinq 1.xlsx';

void main() {
  test('read-only opens Excel with /r and the quoted path', () async {
    final run = _Runner();
    final result = await WindowsShareActions(
      runner: run.call,
    ).openReadOnly(_path);
    expect(result, isA<Ok<void, ShareFailure>>());
    expect(
      run.script(0),
      "Start-Process -FilePath 'excel.exe' -ArgumentList "
      "@('/r', '\"$_path\"') -ErrorAction Stop",
    );
  });

  test('edit opens the file with its default program', () async {
    final run = _Runner();
    await WindowsShareActions(runner: run.call).openForEdit(_path);
    expect(run.script(0), "Start-Process -FilePath '$_path' -ErrorAction Stop");
  });

  test('copying puts the file itself on the clipboard', () async {
    final run = _Runner();
    await WindowsShareActions(runner: run.call).copyFileToClipboard(_path);
    expect(
      run.script(0),
      "Set-Clipboard -LiteralPath '$_path' -ErrorAction Stop",
    );
  });

  test('folder reveal runs Explorer with a literal argument list', () async {
    final run = _Runner(exitCode: 1);
    final result = await WindowsShareActions(
      runner: run.call,
    ).revealInFolder(_path);
    expect(run.calls.single.$1, 'explorer.exe');
    expect(run.calls.single.$2, ['/select,', _path]);
    expect(
      result,
      isA<Ok<void, ShareFailure>>(),
      reason: 'Explorer exits with 1 even when it opened the folder',
    );
  });

  test('the e-mail draft is a mailto link opened by the mail program; '
      'nothing is sent', () async {
    final run = _Runner();
    await WindowsShareActions(runner: run.call).openEmailDraft(
      subject: 'Gündəlik reytinq 2026-12-02',
      body: 'Salam & sağ olun',
    );
    final script = run.script(0);
    expect(script, startsWith("Start-Process -FilePath 'mailto:?subject="));
    final link = script.split("'")[1];
    final uri = Uri.parse(link);
    expect(uri.scheme, 'mailto');
    expect(uri.path, isEmpty, reason: 'no recipient is filled in');
    expect(uri.queryParameters['subject'], 'Gündəlik reytinq 2026-12-02');
    expect(uri.queryParameters['body'], 'Salam & sağ olun');
    expect(link, isNot(contains('+')), reason: 'spaces as %20 for mailto');
  });

  test('single quotes in a path are doubled, so the path stays one literal '
      'string (all quote forms PowerShell accepts)', () async {
    final run = _Runner();
    await WindowsShareActions(
      runner: run.call,
    ).openForEdit(r"C:\a'b\c‘d’e.xlsx");
    expect(
      run.script(0),
      "Start-Process -FilePath 'C:\\a''b\\c‘‘d’’e.xlsx' -ErrorAction Stop",
    );
  });

  test('a program that reports an error or cannot start is a typed '
      'failure', () async {
    final failed = await WindowsShareActions(
      runner: _Runner(exitCode: 1).call,
    ).openReadOnly(_path);
    expect(
      (failed as Err<void, ShareFailure>).error.code,
      ShareFailureCode.actionFailed,
    );
    final missing = await WindowsShareActions(
      runner: _Runner(throws: true).call,
    ).revealInFolder(_path);
    expect(
      (missing as Err<void, ShareFailure>).error.code,
      ShareFailureCode.launchFailed,
    );
  });
}
