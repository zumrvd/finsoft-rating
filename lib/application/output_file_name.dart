import 'package:rating_core/rating_core.dart';

/// Characters a renamed output file may keep (A-025, DESIGN.md Step 8).
final RegExp _notAllowed = RegExp(r'[^A-Za-z0-9_\-. ]');

/// The default output name without `.xlsx`: `{prefix}_{YYYY-MM-DD}` (A-004),
/// or just [prefix] when the run date is unknown.
String defaultOutputBaseName(String prefix, LocalDate? runDate) =>
    runDate == null ? prefix : '${prefix}_${runDate.toIsoString()}';

/// Cleans the name the user typed: keeps only `A–Z a–z 0–9 _ - .` and
/// space, then trims outer spaces. An empty result keeps [current].
String sanitizeOutputBaseName(String typed, {required String current}) {
  final cleaned = typed.replaceAll(_notAllowed, '').trim();
  return cleaned.isEmpty ? current : cleaned;
}
