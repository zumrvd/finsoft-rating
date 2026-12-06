import 'dart:convert';
import 'dart:io';

import 'guard_no_network.dart' show GuardViolation, normalizePath;

export 'guard_no_network.dart' show GuardViolation;

const List<String> _spreadsheetExtensions = <String>['.xlsx', '.xls', '.xlsm'];

const List<String> _neverAllowedExtensions = <String>[
  '.db',
  '.db-wal',
  '.db-shm',
  '.db-journal',
  '.sqlite',
  '.sqlite3',
  '.key',
  '.pem',
  '.pfx',
  '.p12',
];

const List<String> _mustBeIgnoredPaths = <String>[
  'lib/sample.xlsx',
  'sample.xlsm',
  'sample.xls',
  'data.db',
  'data.db-wal',
  'data.db-shm',
  'data.db-journal',
  'data.sqlite',
  'secret.key',
  'logs/app.log',
  'backups/a.db',
  'archive/a.xlsx',
  'quarantine/a.xlsx',
];

const List<String> _mustNotBeIgnoredPaths = <String>[
  'test/fixtures/sample.xlsx',
  'packages/rating_core/test/fixtures/sample.xlsx',
  'test/fixtures/hostile.xlsm',
  'test/fixtures/old.xls',
  'lib/data/backup/backup_service.dart',
  'lib/data/archive/archive_store.dart',
  'lib/features/history/logs_view.dart',
];

bool _isInTestFixtures(String normalizedPath) =>
    normalizedPath.startsWith('test/fixtures/') ||
    normalizedPath.contains('/test/fixtures/');

/// Classifies repository [paths] and returns violations for disallowed
/// spreadsheets outside `test/fixtures/` or sensitive database/key files anywhere.
List<GuardViolation> classifyPaths(Iterable<String> paths) {
  final violations = <GuardViolation>[];

  for (final rawPath in paths) {
    final normalized = normalizePath(rawPath);
    final lower = normalized.toLowerCase();

    var flagged = false;
    for (final ext in _neverAllowedExtensions) {
      if (lower.endsWith(ext)) {
        violations.add(
          GuardViolation(
            path: normalized,
            line: 0,
            message:
                '$normalized:0: Sensitive database/key file "$ext" is never allowed in the repository.',
          ),
        );
        flagged = true;
        break;
      }
    }
    if (flagged) {
      continue;
    }

    for (final ext in _spreadsheetExtensions) {
      if (lower.endsWith(ext) && !_isInTestFixtures(normalized)) {
        violations.add(
          GuardViolation(
            path: normalized,
            line: 0,
            message:
                '$normalized:0: Spreadsheet "$ext" is allowed only inside test/fixtures/.',
          ),
        );
        break;
      }
    }
  }

  return violations;
}

List<String>? _runGitList(List<String> gitArgs) {
  final result = Process.runSync(
    'git',
    <String>['-c', 'core.quotePath=false', ...gitArgs],
    stdoutEncoding: utf8,
    stderrEncoding: utf8,
  );
  if (result.exitCode != 0) {
    stderr.writeln(
      'git ${gitArgs.join(' ')} failed (exit ${result.exitCode}): ${result.stderr}',
    );
    return null;
  }
  final out = result.stdout as String;
  return LineSplitter.split(
    out,
  ).map((line) => line.trimRight()).where((line) => line.isNotEmpty).toList();
}

List<String> _runIgnoreSelfCheck() {
  final failures = <String>[];

  for (final path in _mustBeIgnoredPaths) {
    final result = Process.runSync('git', <String>['check-ignore', '-q', path]);
    if (result.exitCode != 0) {
      failures.add(
        'Ignore self-check failed for "$path": expected ignored (exit 0), got exit ${result.exitCode}.',
      );
    }
  }

  for (final path in _mustNotBeIgnoredPaths) {
    final result = Process.runSync('git', <String>['check-ignore', '-q', path]);
    if (result.exitCode != 1) {
      failures.add(
        'Ignore self-check failed for "$path": expected NOT ignored (exit 1), got exit ${result.exitCode}.',
      );
    }
  }

  return failures;
}

/// CLI entrypoint for the repository data-file and `.gitignore` guard.
void main(List<String> args) {
  var stagedOnly = false;
  for (final arg in args) {
    if (arg == '--staged') {
      stagedOnly = true;
    } else {
      stderr.writeln('Unknown argument: $arg');
      stderr.writeln('Usage: dart run tool/guard_data_files.dart [--staged]');
      exitCode = 1;
      return;
    }
  }

  final candidateSet = <String>{};
  if (stagedOnly) {
    final staged = _runGitList(<String>[
      'diff',
      '--cached',
      '--name-only',
      '--diff-filter=ACMR',
    ]);
    if (staged == null) {
      exitCode = 1;
      return;
    }
    candidateSet.addAll(staged);
  } else {
    final tracked = _runGitList(<String>['ls-files']);
    final untracked = _runGitList(<String>[
      'ls-files',
      '--others',
      '--exclude-standard',
    ]);
    if (tracked == null || untracked == null) {
      exitCode = 1;
      return;
    }
    candidateSet.addAll(tracked);
    candidateSet.addAll(untracked);
  }

  final candidates = candidateSet.toList()..sort();
  final violations = classifyPaths(candidates);
  final selfCheckFailures = _runIgnoreSelfCheck();

  if (violations.isNotEmpty || selfCheckFailures.isNotEmpty) {
    for (final violation in violations) {
      stderr.writeln(violation.message);
    }
    for (final failure in selfCheckFailures) {
      stderr.writeln(failure);
    }
    stderr.writeln(
      'Data-file guard failed (${violations.length} path violation(s), '
      '${selfCheckFailures.length} ignore self-check failure(s)).',
    );
    exitCode = 1;
    return;
  }

  final totalSelfChecks =
      _mustBeIgnoredPaths.length + _mustNotBeIgnoredPaths.length;
  stdout.writeln(
    'Data-file guard passed (${candidates.length} candidate path(s) checked, '
    '$totalSelfChecks ignore self-check(s) passed).',
  );
}
