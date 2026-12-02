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

const Set<String> _forbiddenPackages = <String>{
  'http',
  'dio',
  'chopper',
  'retrofit',
  'web_socket_channel',
  'grpc',
  'webview_flutter',
  'flutter_inappwebview',
  'sentry',
  'sentry_flutter',
  'appcenter',
  'bugsnag_flutter',
  'datadog_flutter_plugin',
  'mixpanel_flutter',
  'posthog_flutter',
  'amplitude_flutter',
  'google_mobile_ads',
};

final RegExp _packageDirectivePattern = RegExp(
  r'''\b(?:import|export)\s+['"]package:([a-zA-Z0-9_]+)(?:/[^'"]*)?['"]''',
);

final RegExp _forbiddenIdentifierPattern = RegExp(
  r'\b(HttpClient|HttpServer|WebSocket|Socket|RawSocket|ServerSocket|RawDatagramSocket)\b',
);

final RegExp _urlLiteralPattern = RegExp(
  r'https?://',
  caseSensitive: false,
);

// Requires a non-empty reason token after `guard:allow-url`.
final RegExp _allowUrlPattern = RegExp(
  r'guard:allow-url(?::\s*|\s+)\S',
);

final RegExp _topLevelKeyPattern = RegExp(r'^([a-zA-Z0-9_-]+)\s*:');
final RegExp _dependencyEntryPattern = RegExp(
  r'^  ([a-zA-Z0-9_]+)\s*:(?:\s|$)',
);

/// Normalizes Windows backslashes to forward slashes.
String normalizePath(String path) => path.replaceAll('\\', '/');

bool _isForbiddenPackage(String packageName) =>
    _forbiddenPackages.contains(packageName) ||
    packageName.startsWith('firebase_');

GuardViolation _violation(String path, int line, String reason) =>
    GuardViolation(
      path: path,
      line: line,
      message: '$path:$line: $reason',
    );

/// Scans Dart source [content] at [relativePath] for network imports,
/// restricted `url_launcher` usage, raw socket/HTTP identifiers, and URL literals.
List<GuardViolation> scanSource(String relativePath, String content) {
  final normalizedPath = normalizePath(relativePath);
  final violations = <GuardViolation>[];
  final lines = LineSplitter.split(content);

  var lineNumber = 0;
  for (final line in lines) {
    lineNumber++;
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('//')) {
      continue;
    }

    for (final match in _packageDirectivePattern.allMatches(line)) {
      final packageName = match.group(1)!;
      if (_isForbiddenPackage(packageName)) {
        violations.add(
          _violation(
            normalizedPath,
            lineNumber,
            'Forbidden network/telemetry package "$packageName".',
          ),
        );
      } else if (packageName == 'url_launcher' &&
          !normalizedPath.startsWith('lib/features/rating/')) {
        violations.add(
          _violation(
            normalizedPath,
            lineNumber,
            'Package "url_launcher" is allowed only under lib/features/rating/.',
          ),
        );
      }
    }

    for (final match in _forbiddenIdentifierPattern.allMatches(line)) {
      final identifier = match.group(1)!;
      violations.add(
        _violation(
          normalizedPath,
          lineNumber,
          'Forbidden network identifier "$identifier".',
        ),
      );
    }

    if (_urlLiteralPattern.hasMatch(line) && !_allowUrlPattern.hasMatch(line)) {
      violations.add(
        _violation(
          normalizedPath,
          lineNumber,
          'URL literal (http:// or https://) is forbidden without "guard:allow-url <reason>".',
        ),
      );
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
    if (_isForbiddenPackage(packageName)) {
      violations.add(
        _violation(
          normalizedPath,
          lineNumber,
          'Forbidden direct dependency "$packageName".',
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

List<String> _collectPubspecs() {
  final paths = <String>[];
  if (File('pubspec.yaml').existsSync()) {
    paths.add('pubspec.yaml');
  }
  final packagesDir = Directory('packages');
  if (packagesDir.existsSync()) {
    for (final entry in packagesDir.listSync(followLinks: false)) {
      if (entry is Directory) {
        final pubspecPath = normalizePath('${entry.path}/pubspec.yaml');
        if (File(pubspecPath).existsSync()) {
          paths.add(pubspecPath);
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

/// CLI entrypoint for the no-network static guard.
void main() {
  final violations = <GuardViolation>[];

  final sourceFiles = _collectSourceFiles();
  for (final path in sourceFiles) {
    final content = File(path).readAsStringSync();
    violations.addAll(scanSource(path, content));
  }

  final pubspecs = _collectPubspecs();
  for (final path in pubspecs) {
    final content = File(path).readAsStringSync();
    violations.addAll(scanPubspec(path, content));
  }

  if (violations.isNotEmpty) {
    for (final violation in violations) {
      stderr.writeln(violation.message);
    }
    stderr.writeln(
      'No-network guard failed with ${violations.length} violation(s).',
    );
    exitCode = 1;
    return;
  }

  stdout.writeln(
    'No-network guard passed (${sourceFiles.length} Dart file(s), '
    '${pubspecs.length} pubspec(s) scanned).',
  );
}
