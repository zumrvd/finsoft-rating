import 'package:finsoft_rating/application/output_file_name.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';

void main() {
  test('the default name is the prefix and the ISO run date (A-004)', () {
    expect(
      defaultOutputBaseName('Reytinq', LocalDate(2026, 12, 2)),
      'Reytinq_2026-12-02',
    );
    expect(defaultOutputBaseName('Reytinq', null), 'Reytinq');
  });

  test('a rename keeps only A-Z a-z 0-9 _ - . and space (A-025)', () {
    String clean(String typed) =>
        sanitizeOutputBaseName(typed, current: 'Reytinq_2026-12-02');
    expect(clean('Hesabat dekabr_2.v1-son'), 'Hesabat dekabr_2.v1-son');
    expect(clean('Günlük/reytinq'), 'Gnlkreytinq');
    expect(clean(r'a\b:c*d?e"f<g>h|i'), 'abcdefghi');
    expect(clean('=SUM(A1)'), 'SUMA1');
    expect(clean('  boşluq  '), 'boluq');
  });

  test('an empty or all-removed name keeps the old name', () {
    expect(sanitizeOutputBaseName('', current: 'X_1'), 'X_1');
    expect(sanitizeOutputBaseName('   ', current: 'X_1'), 'X_1');
    expect(sanitizeOutputBaseName('əöüğış', current: 'X_1'), 'X_1');
  });
}
