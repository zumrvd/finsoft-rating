/// Telemetry guard for CI (A-013, implemented in S16A).
///
/// Fails when any Dart file under `lib/` or `packages/*/lib`, any
/// `pubspec.yaml` `dependencies:` block, or any `pubspec.lock` names an
/// analytics, telemetry or crash-reporting package. Network use itself is
/// allowed since A-013. The file keeps its old name, `guard_no_network.dart`,
/// so existing CI steps and docs keep working.
library;

import 'dart:convert';
import 'dart:io';

/// Represents a single rule violation detected by a repository guard script.
class GuardViolation {
  /// Creates a [GuardViolation] with the file [path], 1-based [line] (or 0 if
  /// path-level), and formatted [message].
  const GuardViolation({
    required this.path,
    required this.line,
    required this.message,
  });

  /// Normalized forward-slash relative path of the offending file.
  final String path;

  /// 1-based line number of the violation, or 0 for path-only checks.
  final int line;

  /// Violation message formatted as `path:line: reason`.
  final String message;

  @override
  String toString() => message;
}

// A-013 (S16A): the app may use the network, so HTTP clients, sockets,
// URLs and url_launcher are allowed. Telemetry stays forbidden (AGENTS §2.7):
// this guard bans analytics, telemetry and crash-reporting packages. The CLI
// keeps its old name so CI does not change.

/// Vendor or purpose words: a package whose `_`-separated name contains one
/// of them as a whole word is banned (`sentry_flutter`, `flutter_segment`).
const Set<String> _telemetryWords = <String>{
  'sentry',
  'crashlytics',
  'analytics',
  'telemetry',
  'appcenter',
  'bugsnag',
  'datadog',
  'mixpanel',
  'amplitude',
  'segment',
  'posthog',
  'newrelic',
  'instabug',
  'rollbar',
  'raygun',
  'uxcam',
  'smartlook',
  'flurry',
  'countly',
  'matomo',
  'appsflyer',
};

/// Banned names that the word rule does not catch.
const Set<String> _telemetryPackages = <String>{
  'firebase_performance',
  'google_mobile_ads',
};

/// Whether [packageName] is an analytics, telemetry or crash-reporting
/// package that must never become a dependency.
bool isTelemetryPackage(String packageName) =>
    _telemetryPackages.contains(packageName) ||
    packageName.split('_').any(_telemetryWords.contains);

final RegExp _packageDirectivePattern = RegExp(
  r'''\b(?:import|export)\s+['"]package:([a-zA-Z0-9_]+)(?:/[^'"]*)?['"]''',
);

final RegExp _topLevelKeyPattern = RegExp(r'^([a-zA-Z0-9_-]+)\s*:');
final RegExp _dependencyEntryPattern = RegExp(
  r'^  ([a-zA-Z0-9_]+)\s*:(?:\s|$)',
);

/// Normalizes Windows backslashes to forward slashes.
String normalizePath(String path) => path.replaceAll('\\', '/');

GuardViolation _violation(String path, int line, String reason) =>
    GuardViolation(path: path, line: line, message: '$path:$line: $reason');

/// Scans Dart source [content] at [relativePath] for imports or exports of
/// telemetry packages. Lines starting with `//` are ignored.
List<GuardViolation> scanSource(String relativePath, String content) {
  final normalizedPath = normalizePath(relativePath);
  final violations = <GuardViolation>[];

  var lineNumber = 0;
  for (final line in LineSplitter.split(content)) {
    lineNumber++;
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('//')) {
      continue;
    }
    for (final match in _packageDirectivePattern.allMatches(line)) {
      final packageName = match.group(1)!;
      if (isTelemetryPackage(packageName)) {
        violations.add(
          _violation(
            normalizedPath,
            lineNumber,
            'Forbidden telemetry package "$packageName".',
          ),
        );
      }
    }
  }
  return violations;
}

/// Scans a `pubspec.yaml` [content] at [relativePath] for forbidden direct
/// runtime dependencies under the top-level `dependencies:` block.
List<GuardViolation> scanPubspec(String relativePath, String content) {
  final normalizedPath = normalizePath(relativePath);
  final violations = <GuardViolation>[];
  final lines = LineSplitter.split(content);

  var inDependencies = false;
  var lineNumber = 0;
  for (final line in lines) {
    lineNumber++;
    final trimmedLeft = line.trimLeft();
    if (trimmedLeft.isEmpty || trimmedLeft.startsWith('#')) {
      continue;
    }

    final isTopLevel = !line.startsWith(' ') && !line.startsWith('\t');
    if (isTopLevel) {
      final topMatch = _topLevelKeyPattern.firstMatch(line);
      inDependencies = topMatch != null && topMatch.group(1) == 'dependencies';
      continue;
    }

    if (!inDependencies) {
      continue;
    }

    final depMatch = _dependencyEntryPattern.firstMatch(line);
    if (depMatch == null) {
      continue;
    }

    final packageName = depMatch.group(1)!;
    if (isTelemetryPackage(packageName)) {
      violations.add(
        _violation(
          normalizedPath,
          lineNumber,
          'Forbidden telemetry dependency "$packageName".',
        ),
      );
    }
  }

  return violations;
}

/// Scans a `pubspec.lock` [content] at [relativePath] for telemetry packages
/// pulled in directly or transitively (entries under `packages:`).
List<GuardViolation> scanLockfile(String relativePath, String content) {
  final normalizedPath = normalizePath(relativePath);
  final violations = <GuardViolation>[];
  var inPackages = false;
  var lineNumber = 0;
  for (final line in LineSplitter.split(content)) {
    lineNumber++;
    if (line.trim().isEmpty) continue;
    final isTopLevel = !line.startsWith(' ');
    if (isTopLevel) {
      inPackages = line.startsWith('packages:');
      continue;
    }
    final entry = inPackages ? _dependencyEntryPattern.firstMatch(line) : null;
    if (entry != null && isTelemetryPackage(entry.group(1)!)) {
      violations.add(
        _violation(
          normalizedPath,
          lineNumber,
          'Forbidden telemetry package "${entry.group(1)}" in lockfile.',
        ),
      );
    }
  }
  return violations;
}

List<String> _collectDartFiles(String rootDir) {
  final dir = Directory(rootDir);
  if (!dir.existsSync()) {
    return <String>[];
  }
  final paths = <String>[];
  for (final entity in dir.listSync(recursive: true, followLinks: false)) {
    if (entity is File && entity.path.toLowerCase().endsWith('.dart')) {
      paths.add(normalizePath(entity.path));
    }
  }
  paths.sort();
  return paths;
}

List<String> _collectPackageFiles(String fileName) {
  final paths = <String>[];
  if (File(fileName).existsSync()) {
    paths.add(fileName);
  }
  final packagesDir = Directory('packages');
  if (packagesDir.existsSync()) {
    for (final entry in packagesDir.listSync(followLinks: false)) {
      if (entry is Directory) {
        final path = normalizePath('${entry.path}/$fileName');
        if (File(path).existsSync()) {
          paths.add(path);
        }
      }
    }
  }
  paths.sort();
  return paths;
}

List<String> _collectSourceFiles() {
  final paths = <String>[..._collectDartFiles('lib')];
  final packagesDir = Directory('packages');
  if (packagesDir.existsSync()) {
    for (final entry in packagesDir.listSync(followLinks: false)) {
      if (entry is Directory) {
        final libDir = normalizePath('${entry.path}/lib');
        paths.addAll(_collectDartFiles(libDir));
      }
    }
  }
  paths.sort();
  return paths;
}

/// CLI entrypoint for the telemetry guard (historical name: no-network).
void main() {
  final violations = <GuardViolation>[];

  final sourceFiles = _collectSourceFiles();
  for (final path in sourceFiles) {
    final content = File(path).readAsStringSync();
    violations.addAll(scanSource(path, content));
  }

  final pubspecs = _collectPackageFiles('pubspec.yaml');
  for (final path in pubspecs) {
    final content = File(path).readAsStringSync();
    violations.addAll(scanPubspec(path, content));
  }
  final lockfiles = _collectPackageFiles('pubspec.lock');
  for (final path in lockfiles) {
    violations.addAll(scanLockfile(path, File(path).readAsStringSync()));
  }

  if (violations.isNotEmpty) {
    for (final violation in violations) {
      stderr.writeln(violation.message);
    }
    stderr.writeln(
      'Telemetry guard failed with ${violations.length} violation(s).',
    );
    exitCode = 1;
    return;
  }

  stdout.writeln(
    'Telemetry guard passed (${sourceFiles.length} Dart file(s), '
    '${pubspecs.length} pubspec(s), ${lockfiles.length} lockfile(s) scanned).',
  );
}
