import 'package:rating_core/rating_core.dart';
import 'package:test/test.dart';

void main() {
  group('toNfc', () {
    test('returns empty string for empty input', () {
      expect(toNfc(''), '');
    });

    test('composes Azerbaijani and Latin NFD sequences into NFC', () {
      expect(toNfc('I\u0307'), '\u0130'); // İ
      expect(toNfc('A\u0308'), '\u00C4'); // Ä
      expect(toNfc('a\u0308'), '\u00E4'); // ä
      expect(toNfc('O\u0308'), '\u00D6'); // Ö
      expect(toNfc('o\u0308'), '\u00F6'); // ö
      expect(toNfc('U\u0308'), '\u00DC'); // Ü
      expect(toNfc('u\u0308'), '\u00FC'); // ü
      expect(toNfc('C\u0327'), '\u00C7'); // Ç
      expect(toNfc('c\u0327'), '\u00E7'); // ç
      expect(toNfc('S\u0327'), '\u015E'); // Ş
      expect(toNfc('s\u0327'), '\u015F'); // ş
      expect(toNfc('G\u0306'), '\u011E'); // Ğ
      expect(toNfc('g\u0306'), '\u011F'); // ğ
    });

    test(
      'keeps lowercase i + combining dot above uncomposed per Unicode NFC',
      () {
        expect(toNfc('i\u0307lkin'), 'i\u0307lkin');
      },
    );

    test('reorders multiple combining marks by canonical combining class', () {
      // Acute (CCC 230) before cedilla (CCC 202) reorders then composes to Ḉ / ḉ.
      expect(toNfc('C\u0301\u0327'), '\u1E08');
      expect(toNfc('c\u0301\u0327'), '\u1E09');

      // Diaeresis (CCC 230) before dot below (CCC 220) reorders so a+\u0308 -> ä.
      expect(toNfc('a\u0308\u0323'), '\u00E4\u0323');

      // Two leading combining marks reorder without a starter.
      expect(toNfc('\u0308\u0327'), '\u0327\u0308');

      // Blocking same-CCC combining marks do not skip each other; following starter resets.
      expect(toNfc('x\u0301\u0302a'), 'x\u0301\u0302a');
    });

    test('is idempotent on already-NFC strings including multi-mark chars', () {
      const sample =
          'Nigar \u018Fliyeva \u0130lkin \u00C7inar\u0259 \u015E\u0259fa '
          '\u00DClvi G\u00FCnel \u00D6m\u00FCr \u011E\u0259dir \u1E08';
      expect(toNfc(sample), sample);
      expect(toNfc(toNfc('C\u0301\u0327')), '\u1E08');
    });
  });

  group('stripInvisibleAndControl', () {
    test('returns empty string for empty input', () {
      expect(stripInvisibleAndControl(''), '');
    });

    test(
      'strips zero-width and ASCII control chars and normalizes NBSP/NNBSP',
      () {
        const raw =
            '\uFEFF\u0000A\u200B\u0009B\u00A0C\u202FD\u200C\u200D\u001F\u007FE';
        expect(stripInvisibleAndControl(raw), 'AB C DE');
      },
    );
  });
}
