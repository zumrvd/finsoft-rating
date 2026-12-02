import 'package:glados/glados.dart';
import 'package:rating_core/rating_core.dart';

const List<String> _mixedTokens = <String>[
  'A',
  'a',
  'B',
  'C',
  'Ç',
  'ç',
  'D',
  'E',
  'e',
  'Ə',
  'ə',
  'F',
  'G',
  'g',
  'Ğ',
  'ğ',
  'H',
  'X',
  'I',
  'ı',
  'İ',
  'i',
  'J',
  'K',
  'Q',
  'L',
  'M',
  'N',
  'O',
  'o',
  'Ö',
  'ö',
  'P',
  'R',
  'S',
  's',
  'Ş',
  'ş',
  'T',
  'U',
  'u',
  'Ü',
  'ü',
  'V',
  'Y',
  'Z',
  '0',
  '1',
  '5',
  '9',
  ' ',
  '\t',
  '.',
  '-',
  ',',
  '/',
  '\u0307',
  '\u0308',
  '\u0327',
  '\u0306',
  '\u0301',
  '\u200B',
  '\uFEFF',
];

const List<String> _precomposedTokens = <String>[
  'A',
  'a',
  'B',
  'b',
  'C',
  'c',
  'Ç',
  'ç',
  'D',
  'd',
  'E',
  'e',
  'Ə',
  'ə',
  'F',
  'f',
  'G',
  'g',
  'Ğ',
  'ğ',
  'H',
  'h',
  'X',
  'x',
  'I',
  'ı',
  'İ',
  'i',
  'J',
  'j',
  'K',
  'k',
  'Q',
  'q',
  'L',
  'l',
  'M',
  'm',
  'N',
  'n',
  'O',
  'o',
  'Ö',
  'ö',
  'P',
  'p',
  'R',
  'r',
  'S',
  's',
  'Ş',
  'ş',
  'T',
  't',
  'U',
  'u',
  'Ü',
  'ü',
  'V',
  'v',
  'Y',
  'y',
  'Z',
  'z',
  '0',
  '2',
  '7',
  ' ',
  '.',
  '-',
];

const List<String> _iFamily = <String>['I', 'İ', 'ı', 'i'];

void main() {
  Generator<String> mixedString() => any
      .listWithLengthInRange(0, 24, any.choose(_mixedTokens))
      .map((tokens) => tokens.join());

  Generator<String> precomposedString() => any
      .listWithLengthInRange(1, 20, any.choose(_precomposedTokens))
      .map((tokens) => tokens.join());

  group('Names & collation property-based tests', () {
    Glados(
      mixedString(),
      ExploreConfig(initialSize: 10, numRuns: 300, random: Random(2001)),
    ).test('toNfc and buildNameKey are idempotent', (raw) {
      final nfcOnce = toNfc(raw);
      expect(toNfc(nfcOnce), equals(nfcOnce));

      final keyOnce = buildNameKey(raw);
      expect(buildNameKey(keyOnce), equals(keyOnce));

      final displayOnce = normalizeDisplayName(raw);
      expect(normalizeDisplayName(displayOnce), equals(displayOnce));
    });

    Glados2(
      mixedString(),
      mixedString(),
      ExploreConfig(initialSize: 10, numRuns: 300, random: Random(2002)),
    ).test('AzerbaijaniCollation.compare is antisymmetric and reflexive', (
      a,
      b,
    ) {
      expect(AzerbaijaniCollation.compare(a, a), equals(0));
      expect(
        AzerbaijaniCollation.compare(a, b).sign,
        equals(-AzerbaijaniCollation.compare(b, a).sign),
      );
      expect(
        AzerbaijaniCollation.compare(a, b) == 0,
        equals(normalizeDisplayName(a) == normalizeDisplayName(b)),
      );
    });

    Glados3(
      mixedString(),
      mixedString(),
      mixedString(),
      ExploreConfig(initialSize: 10, numRuns: 300, random: Random(2003)),
    ).test('AzerbaijaniCollation.compare is transitive', (a, b, c) {
      if (AzerbaijaniCollation.compare(a, b) <= 0 &&
          AzerbaijaniCollation.compare(b, c) <= 0) {
        expect(AzerbaijaniCollation.compare(a, c) <= 0, isTrue);
      }
      if (AzerbaijaniCollation.compare(a, b) == 0 &&
          AzerbaijaniCollation.compare(b, c) == 0) {
        expect(AzerbaijaniCollation.compare(a, c), equals(0));
      }
    });

    Glados2(
      precomposedString(),
      any.listWithLengthInRange(1, 20, any.intInRange(0, 4)),
      ExploreConfig(initialSize: 10, numRuns: 300, random: Random(2004)),
    ).test('replacing I/İ/ı/i with one another preserves buildNameKey', (
      base,
      choices,
    ) {
      final buffer = StringBuffer();
      var choiceIndex = 0;
      for (final rune in base.runes) {
        final ch = String.fromCharCode(rune);
        if (_iFamily.contains(ch)) {
          buffer.write(_iFamily[choices[choiceIndex % choices.length]]);
          choiceIndex++;
        } else {
          buffer.write(ch);
        }
      }
      expect(buildNameKey(buffer.toString()), equals(buildNameKey(base)));
    });

    final diacriticPairs = <({String upper, String lower, String ascii})>[
      (upper: 'Ə', lower: 'ə', ascii: 'e'),
      (upper: 'Ö', lower: 'ö', ascii: 'o'),
      (upper: 'Ü', lower: 'ü', ascii: 'u'),
      (upper: 'Ş', lower: 'ş', ascii: 's'),
      (upper: 'Ç', lower: 'ç', ascii: 'c'),
      (upper: 'Ğ', lower: 'ğ', ascii: 'g'),
    ];

    for (var i = 0; i < diacriticPairs.length; i++) {
      final pair = diacriticPairs[i];
      Glados2(
        precomposedString(),
        any.bool,
        ExploreConfig(initialSize: 10, numRuns: 200, random: Random(2100 + i)),
      ).test('replacing ${pair.upper}/${pair.lower} with ${pair.ascii} '
          'never equals original buildNameKey', (prefix, useUpper) {
        final injected = '$prefix${useUpper ? pair.upper : pair.lower}';
        final folded = injected
            .replaceAll(pair.upper, pair.ascii.toUpperCase())
            .replaceAll(pair.lower, pair.ascii);
        expect(buildNameKey(folded), isNot(equals(buildNameKey(injected))));
      });
    }
  });
}
