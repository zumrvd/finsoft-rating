import 'package:rating_core/rating_core.dart';

/// One line of the İşçilər list.
final class RosterRow {
  /// Creates a [RosterRow].
  const RosterRow({
    required this.number,
    required this.employeeId,
    required this.name,
  });

  /// Position in the shown list, from 1 (renumbered after a search).
  final int number;

  /// Roster ID.
  final String employeeId;

  /// Roster spelling, as in the final file.
  final String name;
}

/// The read-only İşçilər list (A-019, DESIGN §12): active employees only,
/// in Azerbaijani alphabet order (ties by ID, so the order never changes
/// between starts), with the guide's search. Pure Dart, no IO.
final class RosterListing {
  RosterListing._(this.rows);

  /// Builds the list from [employees]; inactive employees are left out.
  factory RosterListing.of(List<Employee> employees) {
    final active = [
      for (final e in employees)
        if (e.isActive) e,
    ];
    active.sort((a, b) {
      final byName = AzerbaijaniCollation.compare(a.fullName, b.fullName);
      return byName != 0 ? byName : a.id.compareTo(b.id);
    });
    return RosterListing._(_numbered(active.map((e) => (e.id, e.fullName))));
  }

  /// Every active employee, numbered from 1.
  final List<RosterRow> rows;

  /// How many employees are active ("{n} aktiv").
  int get activeCount => rows.length;

  /// The guide's search: a case-insensitive contains-match on the name
  /// (`I`, `İ`, `ı`, `i` count as one letter, like name matching), with
  /// the hits numbered again from 1. A blank query lists everyone.
  List<RosterRow> search(String query) {
    final key = buildNameKey(query);
    if (key.isEmpty) return rows;
    return _numbered([
      for (final r in rows)
        if (buildNameKey(r.name).contains(key)) (r.employeeId, r.name),
    ]);
  }

  static List<RosterRow> _numbered(Iterable<(String, String)> items) {
    var n = 0;
    return List.unmodifiable([
      for (final (id, name) in items)
        RosterRow(number: ++n, employeeId: id, name: name),
    ]);
  }
}
