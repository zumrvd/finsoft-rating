import 'package:flutter_test/flutter_test.dart';

import '../../tool/check_core_coverage.dart';

String _file(String path, {required List<int> lineHits, List<String>? brda}) {
  final b = StringBuffer('SF:$path\n');
  for (var i = 0; i < lineHits.length; i++) {
    b.writeln('DA:${i + 1},${lineHits[i]}');
  }
  for (final entry in brda ?? const <String>[]) {
    b.writeln('BRDA:$entry');
  }
  b.writeln('end_of_record');
  return b.toString();
}

String _fullyCovered() => [
  for (final g in criticalGroups)
    _file(
      '/r/packages/rating_core/lib/src/$g/a.dart',
      lineHits: [1, 1],
      brda: ['1,0,0,1', '1,0,1,2'],
    ),
].join();

void main() {
  test('passes when critical groups are fully covered', () {
    expect(findViolations(parseLcov(_fullyCovered())), isEmpty);
  });

  test('handles Windows path separators', () {
    final lcov = _fullyCovered().replaceAll('/', r'\');
    expect(findViolations(parseLcov(lcov)), isEmpty);
  });

  test('fails on one missed line in a critical group', () {
    final lcov =
        _fullyCovered() + _file('/r/lib/src/money/b.dart', lineHits: [1, 0]);
    expect(
      findViolations(parseLcov(lcov)),
      contains(startsWith('money lines')),
    );
  });

  test('fails on one untaken branch in a critical group', () {
    final lcov =
        _fullyCovered() +
        _file(
          '/r/lib/src/ranking/b.dart',
          lineHits: [1],
          brda: ['3,0,0,1', '3,0,1,-'],
        );
    expect(
      findViolations(parseLcov(lcov)),
      contains(startsWith('ranking branches')),
    );
  });

  test('fails when overall lines drop below 95%', () {
    final lcov =
        _fullyCovered() +
        _file('/r/lib/src/names/n.dart', lineHits: [0, 0, 0, 1]);
    // 9/12 lines overall = 75%.
    expect(
      findViolations(parseLcov(lcov)),
      contains(startsWith('overall lines')),
    );
  });

  test('non-critical groups may miss branches if overall lines hold', () {
    final lcov =
        _fullyCovered() +
        _file(
          '/r/lib/src/names/n.dart',
          lineHits: List.filled(10, 1),
          brda: ['1,0,0,-'],
        );
    expect(findViolations(parseLcov(lcov)), isEmpty);
  });

  test('fails closed on empty input or a missing critical group', () {
    expect(findViolations(parseLcov('')), contains('no coverage data found'));
    final noMoney = _fullyCovered()
        .split('end_of_record\n')
        .skip(1)
        .join('end_of_record\n');
    expect(
      findViolations(parseLcov(noMoney)),
      contains('critical group "money" has no coverage data'),
    );
  });
}
