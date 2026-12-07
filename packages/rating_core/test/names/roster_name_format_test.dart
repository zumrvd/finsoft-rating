import 'package:rating_core/rating_core.dart';
import 'package:test/test.dart';

/// A-020: roster names are lower-case English letters as `ad. soyad`.
void main() {
  group('isValidRosterName accepts', () {
    for (final name in <String>[
      'nigar. aliyeva',
      'orkhan. hasanov',
      'leyla. isgenderova',
      'a. b',
    ]) {
      test('"$name"', () => expect(isValidRosterName(name), isTrue));
    }
  });

  group('isValidRosterName refuses', () {
    for (final name in <String>[
      '',
      'Nigar Əliyeva',
      'nigar aliyeva',
      'Nigar. aliyeva',
      'nigar. Aliyeva',
      'nigar.aliyeva',
      'nigar.  aliyeva',
      ' nigar. aliyeva',
      'nigar. aliyeva ',
      'nigar. əliyeva',
      'gunel. qasımova',
      'nigar. aliyeva-huseynova',
      'nigar. aliyeva hasanova',
      'nigar. ',
      '. aliyeva',
      'nigar1. aliyeva',
      '=nigar. aliyeva',
      'nigar. aliyeva​',
    ]) {
      test('"${name.codeUnits.length > 20 ? name.substring(0, 20) : name}" '
          '(${name.length} chars)', () {
        expect(isValidRosterName(name), isFalse);
      });
    }
  });

  test('a name longer than maxEmployeeNameLength is refused', () {
    final long = '${'a' * 60}. ${'b' * 60}';
    expect(isValidRosterName(long), isFalse);
  });
}
