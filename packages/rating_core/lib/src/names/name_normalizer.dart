import 'unicode_nfc.dart';

/// Maximum allowed length (in Unicode scalar values / runes) for a normalized
/// employee display name.
///
/// Callers must check [isDisplayNameTooLong] and flag/reject oversized names
/// explicitly rather than truncating silently.
const int maxEmployeeNameLength = 100;

final RegExp _whitespaceRun = RegExp(r'\s+');

const Map<int, int> _uppercaseToLowercase = <int, int>{
  // Azerbaijani non-ASCII uppercase
  0x018F: 0x0259, // Ə -> ə
  0x00C7: 0x00E7, // Ç -> ç
  0x015E: 0x015F, // Ş -> ş
  0x011E: 0x011F, // Ğ -> ğ
  0x00D6: 0x00F6, // Ö -> ö
  0x00DC: 0x00FC, // Ü -> ü
  // Common Latin-1 / European uppercase supported by NFC scope
  0x00C0: 0x00E0, // À -> à
  0x00C1: 0x00E1, // Á -> á
  0x00C2: 0x00E2, // Â -> â
  0x00C3: 0x00E3, // Ã -> ã
  0x00C4: 0x00E4, // Ä -> ä
  0x00C5: 0x00E5, // Å -> å
  0x00C8: 0x00E8, // È -> è
  0x00C9: 0x00E9, // É -> é
  0x00CA: 0x00EA, // Ê -> ê
  0x00CB: 0x00EB, // Ë -> ë
  0x00CC: 0x00EC, // Ì -> ì
  0x00CD: 0x00ED, // Í -> í
  0x00CE: 0x00EE, // Î -> î
  0x00CF: 0x00EF, // Ï -> ï
  0x00D1: 0x00F1, // Ñ -> ñ
  0x00D2: 0x00F2, // Ò -> ò
  0x00D3: 0x00F3, // Ó -> ó
  0x00D4: 0x00F4, // Ô -> ô
  0x00D5: 0x00F5, // Õ -> õ
  0x00D9: 0x00F9, // Ù -> ù
  0x00DA: 0x00FA, // Ú -> ú
  0x00DB: 0x00FB, // Û -> û
  0x00DD: 0x00FD, // Ý -> ý
  0x0106: 0x0107, // Ć -> ć
  0x010C: 0x010D, // Č -> č
  0x0143: 0x0144, // Ń -> ń
  0x015A: 0x015B, // Ś -> ś
  0x0160: 0x0161, // Š -> š
  0x0178: 0x00FF, // Ÿ -> ÿ
  0x0179: 0x017A, // Ź -> ź
  0x017B: 0x017C, // Ż -> ż
  0x017D: 0x017E, // Ž -> ž
  0x0218: 0x0219, // Ș -> ș
  0x021A: 0x021B, // Ț -> ț
  0x1E08: 0x1E09, // Ḉ -> ḉ
};

/// Cleans [raw] for display by stripping invisible/control characters, converting
/// to Unicode NFC, trimming outer whitespace, and collapsing inner whitespace
/// runs to a single ASCII space.
///
/// Never truncates; use [isDisplayNameTooLong] to check [maxEmployeeNameLength].
String normalizeDisplayName(String raw) {
  final stripped = stripInvisibleAndControl(raw);
  final nfc = toNfc(stripped);
  return nfc.trim().replaceAll(_whitespaceRun, ' ');
}

/// Returns `true` when [normalized] exceeds [maxEmployeeNameLength] runes.
bool isDisplayNameTooLong(String normalized) =>
    normalized.runes.length > maxEmployeeNameLength;

/// Builds the deterministic matching key for [raw].
///
/// Runs [normalizeDisplayName], then folds case per character:
/// - `I` (`U+0049`), `İ` (`U+0130`), `ı` (`U+0131`), and `i` (`U+0069`) all
///   map to `'i'`, and an immediately following combining dot above (`\u0307`)
///   is dropped so `"i\u0307lkin"` and `"I\u0307lkin"` both yield `"ilkin"`.
/// - ASCII `A-Z` and Azerbaijani/Latin uppercase letters map to their own
///   lowercase forms.
/// - Diacritics (`ə`/`e`, `ö`/`o`, `ü`/`u`, `ş`/`s`, `ç`/`c`, `ğ`/`g`) are never
///   folded to ASCII equivalents.
String buildNameKey(String raw) {
  final normalized = normalizeDisplayName(raw);
  if (normalized.isEmpty) {
    return '';
  }

  final buffer = StringBuffer();
  var previousWasI = false;

  for (final rune in normalized.runes) {
    if (rune == 0x0049 || rune == 0x0130 || rune == 0x0131 || rune == 0x0069) {
      buffer.writeCharCode(0x0069);
      previousWasI = true;
      continue;
    }
    if (rune == 0x0307 && previousWasI) {
      previousWasI = false;
      continue;
    }
    previousWasI = false;

    if (rune >= 0x0041 && rune <= 0x005A) {
      buffer.writeCharCode(rune + 0x20);
      continue;
    }
    final lower = _uppercaseToLowercase[rune];
    buffer.writeCharCode(lower ?? rune);
  }

  return toNfc(buffer.toString());
}
