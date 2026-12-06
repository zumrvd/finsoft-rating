import 'dart:io';

/// Minimum overall line coverage for `rating_core` (M1 gate).
const double minOverallLinePercent = 95.0;

/// `lib/src/` folders whose lines and branches must be fully covered (M1
/// "100% critical branch coverage").
const List<String> criticalGroups = [
  'money',
  'validation',
  'reconcile',
  'ranking',
];

/// Per-group LCOV totals.
final class CoverageTotals {
  /// Lines found.
  int linesFound = 0;

  /// Lines hit at least once.
  int linesHit = 0;

  /// Branches found.
  int branchesFound = 0;

  /// Branches taken at least once.
  int branchesHit = 0;

  /// Line coverage percentage (100 when there are no lines).
  double get linePercent => linesFound == 0 ? 100 : 100 * linesHit / linesFound;
}

/// Parses LCOV [content] into totals keyed by `lib/src/<group>` (or `lib`).
Map<String, CoverageTotals> parseLcov(String content) {
  final groups = <String, CoverageTotals>{};
  CoverageTotals? current;
  for (final raw in content.split('\n')) {
    final line = raw.trim();
    if (line.startsWith('SF:')) {
      final path = line.substring(3).replaceAll(r'\', '/');
      final marker = path.indexOf('lib/src/');
      final group = marker < 0
          ? 'lib'
          : path.substring(marker + 8).split('/').first;
      current = groups.putIfAbsent(group, CoverageTotals.new);
    } else if (current != null && line.startsWith('DA:')) {
      final hits = int.parse(line.substring(3).split(',')[1]);
      current.linesFound++;
      if (hits > 0) current.linesHit++;
    } else if (current != null && line.startsWith('BRDA:')) {
      final taken = line.substring(5).split(',')[3];
      current.branchesFound++;
      if (taken != '-' && taken != '0') current.branchesHit++;
    }
  }
  return groups;
}

/// Returns human-readable gate violations for [groups]; empty means pass.
List<String> findViolations(Map<String, CoverageTotals> groups) {
  final violations = <String>[];
  final overall = CoverageTotals();
  for (final totals in groups.values) {
    overall
      ..linesFound += totals.linesFound
      ..linesHit += totals.linesHit;
  }
  if (overall.linesFound == 0) {
    violations.add('no coverage data found');
  } else if (overall.linePercent < minOverallLinePercent) {
    violations.add(
      'overall lines ${overall.linePercent.toStringAsFixed(2)}% '
      '< $minOverallLinePercent%',
    );
  }
  for (final name in criticalGroups) {
    final totals = groups[name];
    if (totals == null || totals.linesFound == 0) {
      violations.add('critical group "$name" has no coverage data');
      continue;
    }
    if (totals.linesHit != totals.linesFound) {
      violations.add(
        '$name lines ${totals.linesHit}/${totals.linesFound} (need 100%)',
      );
    }
    if (totals.branchesHit != totals.branchesFound) {
      violations.add(
        '$name branches ${totals.branchesHit}/${totals.branchesFound} '
        '(need 100%)',
      );
    }
  }
  return violations;
}

/// Checks an LCOV file against the M1 coverage thresholds and exits non-zero
/// on any violation. Usage: `dart run tool/check_core_coverage.dart <lcov>`.
void main(List<String> args) {
  if (args.length != 1) {
    stderr.writeln('Usage: dart run tool/check_core_coverage.dart <lcov.info>');
    exitCode = 2;
    return;
  }
  final file = File(args.single);
  if (!file.existsSync()) {
    stderr.writeln('LCOV file not found: ${args.single}');
    exitCode = 2;
    return;
  }
  final groups = parseLcov(file.readAsStringSync());
  for (final entry in groups.entries) {
    final t = entry.value;
    stdout.writeln(
      '${entry.key}: lines ${t.linesHit}/${t.linesFound}, '
      'branches ${t.branchesHit}/${t.branchesFound}',
    );
  }
  final violations = findViolations(groups);
  if (violations.isEmpty) {
    stdout.writeln('Coverage gate passed.');
    return;
  }
  for (final v in violations) {
    stderr.writeln('Coverage gate failed: $v');
  }
  exitCode = 1;
}
