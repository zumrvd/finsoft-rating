import 'package:flutter_test/flutter_test.dart';

import '../../tool/guard_no_network.dart';

void main() {
  group('scanSource', () {
    test('flags package:http import with file path and line number', () {
      final violations = scanSource(
        'lib/data/client.dart',
        "import 'dart:io';\nimport 'package:http/http.dart';\n",
      );

      expect(violations, hasLength(1));
      expect(violations.single.path, 'lib/data/client.dart');
      expect(violations.single.line, 2);
      expect(violations.single.message, startsWith('lib/data/client.dart:2: '));
    });

    test('flags firebase_* package imports and exports', () {
      final violations = scanSource(
        'lib/main.dart',
        'import "package:firebase_core/firebase_core.dart";\n'
            "export 'package:firebase_auth/firebase_auth.dart';\n",
      );

      expect(violations, hasLength(2));
      expect(violations[0].line, 1);
      expect(violations[1].line, 2);
    });

    test('flags HttpClient and Socket identifiers with whole-word match', () {
      final violations = scanSource(
        'lib/data/net.dart',
        'void f() {\n'
            '  final c = HttpClient();\n'
            '  final s = Socket.connect("localhost", 80);\n'
            '  final safeName = "SocketWrapper";\n'
            '}\n',
      );

      expect(violations, hasLength(2));
      expect(violations[0].line, 2);
      expect(violations[1].line, 3);
    });

    test('ignores forbidden words and URLs inside // comment lines', () {
      final violations = scanSource(
        'lib/data/notes.dart',
        "// import 'package:http/http.dart';\n"
            '  // HttpClient() and Socket.connect("a", 1)\n'
            '  // https://example.com\n'
            'const int ok = 1;\n',
      );

      expect(violations, isEmpty);
    });

    test('flags URL literals without guard:allow-url and accepts with reason', () {
      final flagged = scanSource(
        'lib/data/xml.dart',
        "const url = 'https://example.com';\n"
            "const emptyReason = 'http://example.com'; // guard:allow-url   \n",
      );
      expect(flagged, hasLength(2));
      expect(flagged[0].line, 1);
      expect(flagged[1].line, 2);

      final allowed = scanSource(
        'lib/data/xml.dart',
        "const ns = 'https://example.com'; // guard:allow-url namespace URI\n",
      );
      expect(allowed, isEmpty);
    });

    test('guard:allow-url never bypasses package or identifier rules', () {
      final violations = scanSource(
        'lib/features/rating/share.dart',
        "import 'package:http/http.dart'; // guard:allow-url bypass attempt\n"
            "import 'package:url_launcher/url_launcher.dart'; // guard:allow-url ok path\n"
            'final x = HttpClient(); // guard:allow-url bypass attempt\n',
      );

      expect(violations, hasLength(2));
      expect(violations[0].line, 1);
      expect(violations[1].line, 3);

      final disallowedLauncher = scanSource(
        'lib/data/share.dart',
        "import 'package:url_launcher/url_launcher.dart'; // guard:allow-url nope\n",
      );
      expect(disallowedLauncher, hasLength(1));
      expect(disallowedLauncher.single.line, 1);
    });

    test('accepts mailto: and dart:io', () {
      final violations = scanSource(
        'lib/data/file_store.dart',
        "import 'dart:io';\n"
            "const mail = 'mailto:team@example.invalid';\n",
      );

      expect(violations, isEmpty);
    });

    test(
      'allows url_launcher only under lib/features/rating/ including Windows paths',
      () {
        final unixAllowed = scanSource(
          'lib/features/rating/x.dart',
          "import 'package:url_launcher/url_launcher.dart';\n",
        );
        final windowsAllowed = scanSource(
          r'lib\features\rating\x.dart',
          "import 'package:url_launcher/url_launcher.dart';\n",
        );
        final disallowed = scanSource(
          'lib/data/x.dart',
          "import 'package:url_launcher/url_launcher.dart';\n",
        );

        expect(unixAllowed, isEmpty);
        expect(windowsAllowed, isEmpty);
        expect(disallowed, hasLength(1));
        expect(disallowed.single.path, 'lib/data/x.dart');
        expect(disallowed.single.line, 1);
      },
    );
  });

  group('scanPubspec', () {
    test(
      'flags direct forbidden dependencies and ignores dev_dependencies and comments',
      () {
        const pubspec = '''
name: finsoft_rating
dependencies:
  flutter:
    sdk: flutter
  rating_core:
    path: packages/rating_core
  # http: 1.2.0
  http: 1.2.0
  firebase_core: 3.0.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  http: 1.2.0
''';

        final violations = scanPubspec('pubspec.yaml', pubspec);

        expect(violations, hasLength(2));
        expect(violations[0].path, 'pubspec.yaml');
        expect(violations[0].line, 8);
        expect(violations[1].line, 9);
      },
    );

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
}
