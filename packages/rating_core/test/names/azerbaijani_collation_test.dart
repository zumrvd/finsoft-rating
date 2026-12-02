import 'package:rating_core/rating_core.dart';
import 'package:test/test.dart';

void main() {
  group('AzerbaijaniCollation.compare', () {
    test(
      'sorts all 32 Azerbaijani letters in exact uppercase and lowercase order',
      () {
        const uppercaseAlphabet = <String>[
          'A',
          'B',
          'C',
          '\u00C7',
          'D',
          'E',
          '\u018F',
          'F',
          'G',
          '\u011E',
          'H',
          'X',
          'I',
          '\u0130',
          'J',
          'K',
          'Q',
          'L',
          'M',
          'N',
          'O',
          '\u00D6',
          'P',
          'R',
          'S',
          '\u015E',
          'T',
          'U',
          '\u00DC',
          'V',
          'Y',
          'Z',
        ];
        const lowercaseAlphabet = <String>[
          'a',
          'b',
          'c',
          '\u00E7',
          'd',
          'e',
          '\u0259',
          'f',
          'g',
          '\u011F',
          'h',
          'x',
          '\u0131',
          'i',
          'j',
          'k',
          'q',
          'l',
          'm',
          'n',
          'o',
          '\u00F6',
          'p',
          'r',
          's',
          '\u015F',
          't',
          'u',
          '\u00FC',
          'v',
          'y',
          'z',
        ];

        expect(uppercaseAlphabet.length, 32);
        expect(lowercaseAlphabet.length, 32);

        final shuffledUpper = uppercaseAlphabet.reversed.toList()
          ..sort(AzerbaijaniCollation.compare);
        expect(shuffledUpper, uppercaseAlphabet);

        final shuffledLower = lowercaseAlphabet.reversed.toList()
          ..sort(AzerbaijaniCollation.compare);
        expect(shuffledLower, lowercaseAlphabet);
      },
    );

    test('places diacritic and reordered Azerbaijani letters accurately', () {
      expect(AzerbaijaniCollation.compare('C', '\u00C7'), lessThan(0));
      expect(AzerbaijaniCollation.compare('E', '\u018F'), lessThan(0));
      expect(AzerbaijaniCollation.compare('G', '\u011E'), lessThan(0));
      expect(AzerbaijaniCollation.compare('H', 'X'), lessThan(0));
      expect(AzerbaijaniCollation.compare('I', '\u0130'), lessThan(0));
      expect(AzerbaijaniCollation.compare('\u0131', 'i'), lessThan(0));
      expect(AzerbaijaniCollation.compare('K', 'Q'), lessThan(0));
      expect(AzerbaijaniCollation.compare('O', '\u00D6'), lessThan(0));
      expect(AzerbaijaniCollation.compare('S', '\u015E'), lessThan(0));
      expect(AzerbaijaniCollation.compare('U', '\u00DC'), lessThan(0));
    });

    test(
      'normalizes inputs before comparing and handles case tie-breakers',
      () {
        // NFD I + \u0307 equals NFC İ after normalization.
        expect(AzerbaijaniCollation.compare('I\u0307lkin', '\u0130lkin'), 0);
        expect(
          AzerbaijaniCollation.compare(
            '  Nigar \u00A0\u018Fliyeva ',
            'Nigar \u018Fliyeva',
          ),
          0,
        );

        // Equal primary weights fall back to normalized code-unit order.
        expect(AzerbaijaniCollation.compare('A', 'a'), lessThan(0));
        expect(AzerbaijaniCollation.compare('a', 'A'), greaterThan(0));
        expect(
          AzerbaijaniCollation.compare('\u018Fli', '\u0259li'),
          lessThan(0),
        );
      },
    );

    test('places shorter prefix first', () {
      expect(
        AzerbaijaniCollation.compare('\u018Fli', '\u018Fli M\u0259mm\u0259dov'),
        lessThan(0),
      );
      expect(
        AzerbaijaniCollation.compare('\u018Fli M\u0259mm\u0259dov', '\u018Fli'),
        greaterThan(0),
      );
      expect(AzerbaijaniCollation.compare('', 'A'), lessThan(0));
    });

    test(
      'places unknown and non-alphabet characters after Z by code point',
      () {
        final items = <String>['\u00C4', 'w', 'W', '0', '-', 'Z', 'z'];
        items.sort(AzerbaijaniCollation.compare);
        // Weights: Z/z=31, '-'=1045, '0'=1048, 'W'=1087, 'w'=1119, 'Ä'=1196.
        expect(items, <String>['Z', 'z', '-', '0', 'W', 'w', '\u00C4']);
      },
    );

    test(
      'satisfies strict total-order reflexivity, antisymmetry, transitivity',
      () {
        const samples = <String>[
          '',
          'A',
          'a',
          'C',
          '\u00C7',
          'I',
          '\u0131',
          '\u0130',
          'i',
          '\u018Fli',
          '\u018Fli M\u0259mm\u0259dov',
          'Z',
          'W',
          '0',
        ];

        for (final a in samples) {
          expect(AzerbaijaniCollation.compare(a, a), 0);
          for (final b in samples) {
            final ab = AzerbaijaniCollation.compare(a, b);
            final ba = AzerbaijaniCollation.compare(b, a);
            expect(ab.sign, -ba.sign);
            for (final c in samples) {
              final bc = AzerbaijaniCollation.compare(b, c);
              final ac = AzerbaijaniCollation.compare(a, c);
              if (ab < 0 && bc < 0) {
                expect(ac, lessThan(0));
              }
              if (ab == 0 && bc == 0) {
                expect(ac, 0);
              }
            }
          }
        }
      },
    );

    test('sorts the 7 zero-sale mock employees from BLUEPRINT Section 11', () {
      final zeroSaleEmployees = <String>[
        '\u00DClvi C\u0259f\u0259rov',
        'Tural Quliyev',
        '\u015E\u0259fa N\u0259biyeva',
        'Ramin \u018Fhm\u0259dov',
        'Orxan H\u0259s\u0259nli',
        'Leyla Isg\u0259nd\u0259rova',
        '\u00C7inar\u0259 Babayeva',
      ];

      zeroSaleEmployees.sort(AzerbaijaniCollation.compare);

      expect(zeroSaleEmployees, <String>[
        '\u00C7inar\u0259 Babayeva', // Ç
        'Leyla Isg\u0259nd\u0259rova', // L
        'Orxan H\u0259s\u0259nli', // O
        'Ramin \u018Fhm\u0259dov', // R
        '\u015E\u0259fa N\u0259biyeva', // Ş
        'Tural Quliyev', // T
        '\u00DClvi C\u0259f\u0259rov', // Ü
      ]);
    });
  });
}
