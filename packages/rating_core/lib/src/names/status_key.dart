import 'name_normalizer.dart';

/// Builds the deterministic matching key for a sale status token (A-007).
///
/// Applies exactly the same folding as [buildNameKey]: invisible/control
/// characters stripped, Unicode NFC, outer whitespace trimmed, inner
/// whitespace collapsed, case folded with `I`/`İ`/`ı`/`i` treated as one
/// letter, and no other diacritic folding (`Ə`/`E`, `Ö`/`O`, ... stay
/// distinct). Used for row statuses and for every configured status token,
/// so `"TƏSDİQLƏNİB"` and `" təsdiqlənib "` share one key.
String buildStatusKey(String raw) => buildNameKey(raw);
