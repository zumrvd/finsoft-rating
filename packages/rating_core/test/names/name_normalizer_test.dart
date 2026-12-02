import 'package:rating_core/rating_core.dart';
import 'package:test/test.dart';

void main() {
  group('normalizeDisplayName', () {
    test(
      'strips invisible/control chars, converts NBSP, applies NFC, and trims',
      () {
        const raw = '  Nigar   \u00A0 \u018Fliyeva\u200B  ';
        expect(normalizeDisplayName(raw), 'Nigar \u018Fliyeva');

        const nfdRaw = '\uFEFFI\u0307lkin\u202FRzayev\u0007';
        expect(normalizeDisplayName(nfdRaw), '\u0130lkin Rzayev');
      },
    );

    test('returns empty string for whitespace and invisible-only inputs', () {
      expect(normalizeDisplayName(''), '');
      expect(normalizeDisplayName('   \u00A0\u200B\u202F  '), '');
    });

    test('never silently truncates oversized display names', () {
      final overLimit = 'A' * (maxEmployeeNameLength + 25);
      final normalized = normalizeDisplayName('  $overLimit  ');
      expect(normalized.runes.length, maxEmployeeNameLength + 25);
    });
  });

  group('isDisplayNameTooLong', () {
    test('allows up to maxEmployeeNameLength (100) runes and flags 101+', () {
      expect(maxEmployeeNameLength, 100);
      expect(isDisplayNameTooLong('\u018F' * 100), isFalse);
      expect(isDisplayNameTooLong('\u018F' * 101), isTrue);

      // Counts Unicode scalar values (runes), not UTF-16 code units.
      final hundredAstralRunes = '\u{1D400}' * 100;
      expect(hundredAstralRunes.length, 200);
      expect(isDisplayNameTooLong(hundredAstralRunes), isFalse);
      expect(isDisplayNameTooLong('$hundredAstralRunes\u{1D400}'), isTrue);
    });
  });

  group('buildNameKey', () {
    test('returns empty string when normalized name is empty', () {
      expect(buildNameKey(''), '');
      expect(buildNameKey(' \u00A0\u200B '), '');
    });

    test('folds I, İ, ı, i, I\\u0307, and i\\u0307 identically', () {
      const expected = 'ilkin';
      expect(buildNameKey('ILKIN'), expected);
      expect(buildNameKey('\u0130lkin'), expected); // İlkin
      expect(buildNameKey('ilkin'), expected);
      expect(buildNameKey('I\u0307lkin'), expected);
      expect(buildNameKey('i\u0307lkin'), expected);
      expect(buildNameKey('\u0131lk\u0131n'), expected); // ılkın
    });

    test('keeps combining dot above when not preceded by i', () {
      expect(buildNameKey('x\u0307'), 'x\u0307');
      expect(buildNameKey('i\u0307\u0307'), 'i\u0307');
    });

    test('normalizes folded dotless i with combining marks back to NFC', () {
      const input = '\u0131\u0306';
      expect(buildNameKey(input), '\u012D');
      expect(buildNameKey(buildNameKey(input)), buildNameKey(input));
    });

    test(
      'lowercases Azerbaijani and Latin letters without folding diacritics',
      () {
        expect(
          buildNameKey('\u018F \u00D6 \u00DC \u015E \u00C7 \u011E \u00C4'),
          '\u0259 \u00F6 \u00FC \u015F \u00E7 \u011F \u00E4',
        );
        expect(buildNameKey('\u018Fli'), isNot(buildNameKey('Eli')));
        expect(buildNameKey('\u00D6m\u00FCr'), isNot(buildNameKey('Omur')));
        expect(buildNameKey('\u00DCmid'), isNot(buildNameKey('Umid')));
        expect(buildNameKey('\u015E\u0259fa'), isNot(buildNameKey('Sefa')));
        expect(buildNameKey('\u00C7inar\u0259'), isNot(buildNameKey('Cinare')));
        expect(buildNameKey('A\u011Fa'), isNot(buildNameKey('Aga')));
      },
    );
  });
}
