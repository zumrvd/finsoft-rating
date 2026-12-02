import 'name_normalizer.dart';

/// Deterministic comparator implementing the 32-letter Azerbaijani alphabet
/// collation order (`A B C Ç D E Ə F G Ğ H X I İ J K Q L M N O Ö P R S Ş T U Ü V Y Z`).
///
/// Note on `I/ı` vs `İ/i`:
/// - In collation order, dotless `I/ı` (position `12`) strictly precedes dotted
///   `İ/i` (position `13`).
/// - By contrast, `buildNameKey` folds all four (`I`, `İ`, `ı`, `i`) to `'i'`
///   for name matching.
abstract final class AzerbaijaniCollation {
  static const int _nonAlphabetWeightOffset = 1000;

  static const Map<int, int> _alphabetWeights = <int, int>{
    0x0041: 0, 0x0061: 0, // A, a
    0x0042: 1, 0x0062: 1, // B, b
    0x0043: 2, 0x0063: 2, // C, c
    0x00C7: 3, 0x00E7: 3, // Ç, ç
    0x0044: 4, 0x0064: 4, // D, d
    0x0045: 5, 0x0065: 5, // E, e
    0x018F: 6, 0x0259: 6, // Ə, ə
    0x0046: 7, 0x0066: 7, // F, f
    0x0047: 8, 0x0067: 8, // G, g
    0x011E: 9, 0x011F: 9, // Ğ, ğ
    0x0048: 10, 0x0068: 10, // H, h
    0x0058: 11, 0x0078: 11, // X, x
    0x0049: 12, 0x0131: 12, // I, ı (dotless precedes dotted)
    0x0130: 13, 0x0069: 13, // İ, i
    0x004A: 14, 0x006A: 14, // J, j
    0x004B: 15, 0x006B: 15, // K, k
    0x0051: 16, 0x0071: 16, // Q, q
    0x004C: 17, 0x006C: 17, // L, l
    0x004D: 18, 0x006D: 18, // M, m
    0x004E: 19, 0x006E: 19, // N, n
    0x004F: 20, 0x006F: 20, // O, o
    0x00D6: 21, 0x00F6: 21, // Ö, ö
    0x0050: 22, 0x0070: 22, // P, p
    0x0052: 23, 0x0072: 23, // R, r
    0x0053: 24, 0x0073: 24, // S, s
    0x015E: 25, 0x015F: 25, // Ş, ş
    0x0054: 26, 0x0074: 26, // T, t
    0x0055: 27, 0x0075: 27, // U, u
    0x00DC: 28, 0x00FC: 28, // Ü, ü
    0x0056: 29, 0x0076: 29, // V, v
    0x0059: 30, 0x0079: 30, // Y, y
    0x005A: 31, 0x007A: 31, // Z, z
  };

  static int _primaryWeight(int rune) =>
      _alphabetWeights[rune] ?? (_nonAlphabetWeightOffset + rune);

  /// Compares [a] and [b] using Azerbaijani alphabetical order as a strict
  /// total order.
  ///
  /// Both inputs are first normalized with [normalizeDisplayName]. Primary
  /// comparison assigns weights `0..31` to Azerbaijani letters and
  /// `1000 + codePoint` to all other characters, with shorter prefixes sorting
  /// first. Ties in primary weights use code-unit order on the normalized
  /// strings (`normA.compareTo(normB)`), so `compare(a, b) == 0` if and only if
  /// `normalizeDisplayName(a) == normalizeDisplayName(b)`.
  static int compare(String a, String b) {
    final normA = normalizeDisplayName(a);
    final normB = normalizeDisplayName(b);

    final runesA = normA.runes.toList(growable: false);
    final runesB = normB.runes.toList(growable: false);
    final minLength = runesA.length < runesB.length
        ? runesA.length
        : runesB.length;

    for (var i = 0; i < minLength; i++) {
      final weightCmp = _primaryWeight(
        runesA[i],
      ).compareTo(_primaryWeight(runesB[i]));
      if (weightCmp != 0) {
        return weightCmp;
      }
    }

    final lengthCmp = runesA.length.compareTo(runesB.length);
    if (lengthCmp != 0) {
      return lengthCmp;
    }

    return normA.compareTo(normB);
  }
}
