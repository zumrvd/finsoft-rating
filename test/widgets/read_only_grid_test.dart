import 'package:finsoft_rating/theme/tokens.dart';
import 'package:finsoft_rating/widgets/read_only_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'widget_harness.dart';

// Fictional mock rows in the guide's name format.
const _rows = [
  ['1', 'aysel. mammadova'],
  ['2', 'chinare. babayeva'],
  ['3', 'elchin. huseynov'],
];

Future<void> _pump(WidgetTester tester, {bool filter = false}) => pumpInApp(
  tester,
  SizedBox(
    width: 600,
    child: ReadOnlyGrid(
      columns: const [
        GridColumn(label: 'A', flex: 1),
        GridColumn(label: 'B', flex: 3),
      ],
      rows: _rows,
      showFilterRow: filter,
    ),
  ),
);

BoxDecoration _rowDeco(WidgetTester tester, String cell) =>
    decorationOf(tester, find.text(cell));

void main() {
  testWidgets('header: 28 px, primary, bold white 12 px labels', (
    tester,
  ) async {
    await _pump(tester);
    expect(tester.getSize(find.byKey(ReadOnlyGrid.headerKey)).height, 28);
    expect(_rowDeco(tester, 'A').color, AppColors.primary);
    final style = tester.widget<Text>(find.text('A')).style!;
    expect(style.color, AppColors.white);
    expect(style.fontWeight, FontWeight.bold);
    expect(style.fontSize, 12);
  });

  testWidgets('body rows: 27 px, white then zebra, grid text', (tester) async {
    await _pump(tester);
    expect(tester.getSize(find.byKey(const ValueKey('grid-row-0'))).height, 27);
    expect(_rowDeco(tester, 'aysel. mammadova').color, AppColors.white);
    expect(_rowDeco(tester, 'chinare. babayeva').color, AppColors.zebra);
    expect(_rowDeco(tester, 'elchin. huseynov').color, AppColors.white);
    final style = tester.widget<Text>(find.text('aysel. mammadova')).style!;
    expect(style.color, AppColors.gridText);
    expect(style.fontSize, 12);
  });

  testWidgets('a click selects one row at a time', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('chinare. babayeva'));
    await tester.pump();
    expect(_rowDeco(tester, 'chinare. babayeva').color, AppColors.selectedRow);
    expect(
      tester.widget<Text>(find.text('chinare. babayeva')).style!.color,
      AppColors.white,
    );
    await tester.tap(find.text('aysel. mammadova'));
    await tester.pump();
    expect(_rowDeco(tester, 'aysel. mammadova').color, AppColors.selectedRow);
    expect(_rowDeco(tester, 'chinare. babayeva').color, AppColors.zebra);
  });

  testWidgets('footer: funnel, "Filtr yaradın", page sizes with 100 on a '
      'chip, and the total', (tester) async {
    await _pump(tester);
    expect(find.byIcon(AppIcons.funnel), findsOneWidget);
    expect(find.text(l10n.gridCreateFilter), findsOneWidget);
    for (final size in ['10', '20', '50', '250']) {
      expect(find.text(size), findsOneWidget);
    }
    expect(_rowDeco(tester, '100').color, AppColors.pageSizeChip);
    expect(find.text(l10n.gridTotalItems(3)), findsOneWidget);
    expect(find.byKey(ReadOnlyGrid.filterRowKey), findsNothing);
  });

  testWidgets('the optional filter row (30 px, inputs 22 px) narrows the '
      'rows and the total', (tester) async {
    await _pump(tester, filter: true);
    expect(tester.getSize(find.byKey(ReadOnlyGrid.filterRowKey)).height, 30);
    final inputs = find.byType(TextField);
    expect(inputs, findsNWidgets(2));
    expect(tester.getSize(inputs.first).height, 22);
    expect(find.byIcon(AppIcons.search), findsNWidgets(2));

    await tester.enterText(inputs.last, 'BAB');
    await tester.pump();
    expect(find.text('chinare. babayeva'), findsOneWidget);
    expect(find.text('aysel. mammadova'), findsNothing);
    expect(find.text(l10n.gridTotalItems(1)), findsOneWidget);
  });

  testWidgets('custom filter cells replace the text inputs; new rows clear '
      'the selection, a rebuild with the same rows keeps it (S29)', (
    tester,
  ) async {
    var rows = _rows;
    late StateSetter set;
    await pumpInApp(
      tester,
      StatefulBuilder(
        builder: (context, setState) {
          set = setState;
          return SizedBox(
            width: 600,
            child: ReadOnlyGrid(
              columns: const [
                GridColumn(label: 'A', flex: 1),
                GridColumn(label: 'B', flex: 3),
              ],
              rows: [
                for (final r in rows) [...r],
              ],
              filterCells: const [null, Text('custom-filter')],
            ),
          );
        },
      ),
    );
    expect(find.byKey(ReadOnlyGrid.filterRowKey), findsOneWidget);
    expect(find.text('custom-filter'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    await tester.tap(find.text('chinare. babayeva'));
    await tester.pump();
    expect(_rowDeco(tester, 'chinare. babayeva').color, AppColors.selectedRow);

    set(() {}); // Same rows, new list objects.
    await tester.pump();
    expect(_rowDeco(tester, 'chinare. babayeva').color, AppColors.selectedRow);

    set(() => rows = [_rows[0], _rows[1]]);
    await tester.pump();
    expect(
      _rowDeco(tester, 'chinare. babayeva').color,
      isNot(AppColors.selectedRow),
    );
  });
}
