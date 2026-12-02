import 'package:flutter_test/flutter_test.dart';

import '../../tool/guard_data_files.dart';

void main() {
  group('classifyPaths', () {
    test('flags spreadsheets outside test/fixtures and allows them inside', () {
      final violations = classifyPaths(<String>[
        'lib/a.xlsx',
        'test/fixtures/a.xlsx',
        'packages/rating_core/test/fixtures/a.xlsm',
        'mytest/fixtures/a.xlsx',
        'lib/main.dart',
      ]);

      expect(violations, hasLength(2));
      expect(violations.map((v) => v.path), <String>[
        'lib/a.xlsx',
        'mytest/fixtures/a.xlsx',
      ]);
    });

    test('flags database and key files everywhere including test/fixtures', () {
      final violations = classifyPaths(<String>[
        'test/fixtures/x.db',
        'data.db-wal',
        'data.db-shm',
        'data.db-journal',
        'store.sqlite',
        'store.sqlite3',
        'a.key',
        'certs/a.pem',
        'certs/a.pfx',
        'certs/a.p12',
      ]);

      expect(violations, hasLength(10));
    });

    test('normalizes Windows backslash paths before classifying', () {
      final violations = classifyPaths(<String>[
        r'lib\a.xlsx',
        r'test\fixtures\a.xlsx',
        r'packages\rating_core\test\fixtures\a.xlsm',
        r'certs\a.pfx',
      ]);

      expect(violations, hasLength(2));
      expect(violations.map((v) => v.path), <String>[
        'lib/a.xlsx',
        'certs/a.pfx',
      ]);
    });
  });
}
