import 'package:flutter_test/flutter_test.dart';

import '../../tool/guard_no_network.dart';

/// A-013 (S16A): network use is allowed; only telemetry, analytics and
/// crash-reporting packages are banned.
void main() {
  group('isTelemetryPackage', () {
    test('flags known telemetry, analytics and crash-reporting packages', () {
      for (final name in [
        'sentry',
        'sentry_flutter',
        'firebase_analytics',
        'firebase_crashlytics',
        'firebase_performance',
        'appcenter',
        'appcenter_analytics',
        'bugsnag_flutter',
        'datadog_flutter_plugin',
        'mixpanel_flutter',
        'amplitude_flutter',
        'segment_analytics',
        'flutter_segment',
        'posthog_flutter',
        'newrelic_mobile',
        'instabug_flutter',
        'some_telemetry_kit',
      ]) {
        expect(isTelemetryPackage(name), isTrue, reason: name);
      }
    });

    test('allows network and ordinary packages', () {
      for (final name in [
        'http',
        'dio',
        'url_launcher',
        'web_socket_channel',
        'firebase_core',
        'segmented_button_slide',
        'drift',
        'rating_core',
      ]) {
        expect(isTelemetryPackage(name), isFalse, reason: name);
      }
    });
  });

  group('scanSource', () {
    test('flags a telemetry import with file path and line number', () {
      final violations = scanSource(
        'lib/app/boot.dart',
        "import 'dart:io';\n"
            "import 'package:sentry_flutter/sentry_flutter.dart';\n",
      );

      expect(violations, hasLength(1));
      expect(violations.single.path, 'lib/app/boot.dart');
      expect(violations.single.line, 2);
      expect(violations.single.message, startsWith('lib/app/boot.dart:2: '));
    });

    test('flags telemetry exports too, with Windows paths normalized', () {
      final violations = scanSource(
        r'lib\main.dart',
        "export 'package:firebase_crashlytics/firebase_crashlytics.dart';\n",
      );

      expect(violations, hasLength(1));
      expect(violations.single.path, 'lib/main.dart');
    });

    test('allows http, HttpClient, sockets, URLs and url_launcher (A-013)', () {
      final violations = scanSource(
        'lib/data/update_check.dart',
        "import 'dart:io';\n"
            "import 'package:http/http.dart';\n"
            "import 'package:url_launcher/url_launcher.dart';\n"
            'final c = HttpClient();\n'
            'final s = Socket.connect("localhost", 80);\n'
            "const url = 'https://example.invalid/x';\n",
      );

      expect(violations, isEmpty);
    });

    test('ignores telemetry imports inside // comment lines', () {
      final violations = scanSource(
        'lib/data/notes.dart',
        "// import 'package:sentry/sentry.dart';\n"
            'const int ok = 1;\n',
      );

      expect(violations, isEmpty);
    });
  });

  group('scanPubspec', () {
    test('flags direct telemetry dependencies, ignores comments and dev', () {
      const pubspec = '''
name: finsoft_rating
dependencies:
  flutter:
    sdk: flutter
  http: 1.2.0
  # sentry_flutter: 8.0.0
  sentry_flutter: 8.0.0
  firebase_analytics: 11.0.0

dev_dependencies:
  flutter_test:
    sdk: flutter
''';

      final violations = scanPubspec('pubspec.yaml', pubspec);

      expect(violations, hasLength(2));
      expect(violations[0].path, 'pubspec.yaml');
      expect(violations[0].line, 7);
      expect(violations[1].line, 8);
    });

    test('accepts path dependency rating_core without false positives', () {
      const pubspec = '''
name: finsoft_rating
dependencies:
  flutter:
    sdk: flutter
  rating_core:
    path: packages/rating_core
''';

      expect(scanPubspec(r'packages\app\pubspec.yaml', pubspec), isEmpty);
    });
  });

  group('scanLockfile', () {
    test('flags a transitive telemetry package in pubspec.lock', () {
      const lock = '''
packages:
  http:
    dependency: transitive
    description:
      name: http
    version: "1.2.0"
  bugsnag_flutter:
    dependency: transitive
    description:
      name: bugsnag_flutter
    version: "3.0.0"
sdks:
  dart: ">=3.0.0 <4.0.0"
''';

      final violations = scanLockfile('pubspec.lock', lock);

      expect(violations, hasLength(1));
      expect(violations.single.line, 7);
      expect(violations.single.message, contains('bugsnag_flutter'));
    });
  });
}
