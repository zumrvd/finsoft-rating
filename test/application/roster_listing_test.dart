import 'package:finsoft_rating/application/roster/roster_listing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';

Employee _e(String id, String name, {bool active = true}) =>
    Employee(id: id, fullName: name, isActive: active);

void main() {
  // Fictional names only.
  final roster = [
    _e('e1', 'ulvi. jafarov'),
    _e('e2', 'chinare. babayeva'),
    _e('e3', 'ilkin. rzayev'),
    _e('e4', 'xeyal. quliyev', active: false),
    _e('e5', 'aysel. mammadova'),
    _e('e6', 'hasan. aliyev'),
    _e('e7', 'ilaha. karimova'),
    _e('e8', 'xalid. orucov'),
  ];

  test(
    'only active employees, in Azerbaijani alphabet order (h, x, then i), numbered from 1',
    () {
      final listing = RosterListing.of(roster);
      expect(listing.activeCount, 7);
      expect(
        [for (final r in listing.rows) r.name],
        [
          'aysel. mammadova',
          'chinare. babayeva',
          'hasan. aliyev',
          // X comes before I in the Azerbaijani alphabet (not in code points).
          'xalid. orucov',
          'ilaha. karimova',
          'ilkin. rzayev',
          'ulvi. jafarov',
        ],
      );
      expect([for (final r in listing.rows) r.number], [1, 2, 3, 4, 5, 6, 7]);
      expect(listing.rows.first.employeeId, 'e5');
    },
  );

  test('equal names keep a fixed order by ID', () {
    final listing = RosterListing.of([
      _e('b', 'eli. veli'),
      _e('a', 'eli. veli'),
    ]);
    expect([for (final r in listing.rows) r.employeeId], ['a', 'b']);
  });

  test('search is a case-insensitive contains-match on the name and '
      'renumbers the rows; I and İ match i', () {
    final listing = RosterListing.of(roster);
    final hits = listing.search('  IL ');
    expect(
      [for (final r in hits) r.name],
      ['ilaha. karimova', 'ilkin. rzayev'],
    );
    expect([for (final r in hits) r.number], [1, 2]);
    expect(
      [for (final r in listing.search('İLKİN')) r.name],
      ['ilkin. rzayev'],
    );
    expect(listing.search('yev').map((r) => r.name), [
      'chinare. babayeva',
      'hasan. aliyev',
      'ilkin. rzayev',
    ]);
    expect(listing.search(''), hasLength(7));
    expect(listing.search('zzz'), isEmpty);
    expect(listing.search('xeyal'), isEmpty, reason: 'inactive not listed');
  });

  test('an empty roster lists nothing', () {
    final listing = RosterListing.of(const []);
    expect(listing.rows, isEmpty);
    expect(listing.activeCount, 0);
  });
}
