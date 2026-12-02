import '../money/money.dart';
import 'validation_issue.dart';

/// Deterministic tie-breaking strategy when employees share the same total.
enum TieBreakerMode {
  /// Sort by Azerbaijani 32-letter alphabet, then employee ID.
  azerbaijaniAlphabetThenId,
}

/// Configurable rules and operator resolutions governing a rating run.
final class RatingSettings {
  /// Creates validated, immutable [RatingSettings].
  ///
  /// Each token in [approvedStatuses] is normalized via `.trim().toLowerCase()`;
  /// throws [ArgumentError] if any token becomes empty or the resulting set is
  /// empty. Throws [ArgumentError] if [perRowCeiling] is negative or if any
  /// entry in [resolutions] has a key different from `value.issueId`.
  RatingSettings({
    Set<String> approvedStatuses = defaultApprovedStatuses,
    Money? perRowCeiling,
    this.flagZeroAmounts = true,
    this.tieBreakerMode = TieBreakerMode.azerbaijaniAlphabetThenId,
    this.allowZeroSaleActiveEmployees = true,
    Map<String, IssueResolution> resolutions =
        const <String, IssueResolution>{},
  }) : approvedStatuses = _normalizeApprovedStatuses(approvedStatuses),
       perRowCeiling = _validateCeiling(
         perRowCeiling ?? Money.fromMinorUnits(defaultPerRowCeilingMinorUnits),
       ),
       resolutions = _validateResolutions(resolutions);

  /// Default approved status set (`{'approved'}`).
  static const Set<String> defaultApprovedStatuses = <String>{'approved'};

  /// Default per-row ceiling in minor units (`100,000.00`).
  static const int defaultPerRowCeilingMinorUnits = 10000000;

  static Set<String> _normalizeApprovedStatuses(Set<String> rawStatuses) {
    final normalized = <String>{};
    for (final token in rawStatuses) {
      final clean = token.trim().toLowerCase();
      if (clean.isEmpty) {
        throw ArgumentError.value(
          rawStatuses,
          'approvedStatuses',
          'Approved status tokens must not be empty.',
        );
      }
      normalized.add(clean);
    }
    if (normalized.isEmpty) {
      throw ArgumentError.value(
        rawStatuses,
        'approvedStatuses',
        'approvedStatuses must contain at least one token.',
      );
    }
    return Set<String>.unmodifiable(normalized);
  }

  static Money _validateCeiling(Money ceiling) {
    if (ceiling.isNegative) {
      throw ArgumentError.value(
        ceiling,
        'perRowCeiling',
        'perRowCeiling must be non-negative.',
      );
    }
    return ceiling;
  }

  static Map<String, IssueResolution> _validateResolutions(
    Map<String, IssueResolution> rawResolutions,
  ) {
    for (final entry in rawResolutions.entries) {
      if (entry.key != entry.value.issueId) {
        throw ArgumentError.value(
          rawResolutions,
          'resolutions',
          'Resolution map key "${entry.key}" does not match '
              'issueId "${entry.value.issueId}".',
        );
      }
    }
    return Map<String, IssueResolution>.unmodifiable(rawResolutions);
  }

  /// Unmodifiable set of normalized lowercase status tokens treated as approved.
  final Set<String> approvedStatuses;

  /// Non-negative monetary threshold above which a single row requires
  /// confirmation.
  final Money perRowCeiling;

  /// Whether zero-amount approved rows raise a confirmation issue.
  final bool flagZeroAmounts;

  /// Tie-breaking rule when ranked employees have equal totals.
  final TieBreakerMode tieBreakerMode;

  /// Whether active roster employees with zero approved sales are included at
  /// the bottom of the ranking.
  final bool allowZeroSaleActiveEmployees;

  /// Unmodifiable map of [IssueResolution] decisions keyed by `issueId`.
  final Map<String, IssueResolution> resolutions;
}
