import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/tokens.dart';

/// One grid column.
@immutable
final class GridColumn {
  /// Creates a [GridColumn].
  const GridColumn({
    required this.label,
    this.flex = 1,
    this.width,
    this.alignEnd = false,
    this.bold = false,
    this.icon,
  });

  /// Header text from `app_az.arb`.
  final String label;

  /// Share of the remaining width (when [width] is null).
  final int flex;

  /// Fixed width in pixels, if any.
  final double? width;

  /// Right-align the cells (numbers).
  final bool alignEnd;

  /// Bold cell text.
  final bool bold;

  /// Icon before the header label (for marks the font lacks, such as ⚠
  /// and ✕).
  final IconData? icon;
}

/// Draws a cell as a widget (for example a pill) instead of its text;
/// returns `null` to keep the text.
typedef GridCellBuilder = Widget? Function(int row, int column);

/// The guide's read-only data grid (DESIGN.md Step 7): a 28 px primary
/// header, an optional filter row, 27 px zebra rows with single selection,
/// and the footer with the page sizes and the item count. Cells are text
/// only; nothing here can change the data.
final class ReadOnlyGrid extends StatefulWidget {
  /// Creates a [ReadOnlyGrid]. Every row has one cell per column.
  const ReadOnlyGrid({
    required this.columns,
    required this.rows,
    this.showFilterRow = false,
    this.showFooter = true,
    this.cellBuilder,
    this.emptyText,
    this.filterCells,
    this.selectedRow,
    this.onRowTap,
    super.key,
  });

  /// Key of the header row.
  static const Key headerKey = ValueKey('grid-header');

  /// Key of the filter row.
  static const Key filterRowKey = ValueKey('grid-filter');

  /// Page sizes shown in the footer; the middle one is the current size.
  static const List<int> pageSizes = [10, 20, 50, 100, 250];

  /// The page size drawn on its chip.
  static const int currentPageSize = 100;

  /// Columns, left to right.
  final List<GridColumn> columns;

  /// Rows of cell texts.
  final List<List<String>> rows;

  /// Whether to show the filter row.
  final bool showFilterRow;

  /// Whether to show the footer (page sizes and item count).
  final bool showFooter;

  /// Optional widget cells.
  final GridCellBuilder? cellBuilder;

  /// One row of text shown when no row is visible, if given.
  final String? emptyText;

  /// Custom filter widgets, one per column (`null` leaves the cell empty).
  /// When given, the filter row shows these instead of text inputs and the
  /// caller filters [rows] itself.
  final List<Widget?>? filterCells;

  /// The selected row when the caller keeps the selection ([onRowTap]
  /// given); ignored otherwise.
  final int? selectedRow;

  /// Called with the tapped row's index. When given, the caller keeps the
  /// selection and passes it back as [selectedRow].
  final ValueChanged<int>? onRowTap;

  @override
  State<ReadOnlyGrid> createState() => _ReadOnlyGridState();
}

final class _ReadOnlyGridState extends State<ReadOnlyGrid> {
  late final List<String> _filters = List.filled(widget.columns.length, '');
  int? _selected;

  @override
  void didUpdateWidget(ReadOnlyGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Other rows (for example after an outside filter): nothing selected.
    if (!_sameRows(oldWidget.rows, widget.rows)) _selected = null;
  }

  static bool _sameRows(List<List<String>> a, List<List<String>> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].length != b[i].length) return false;
      for (var c = 0; c < a[i].length; c++) {
        if (a[i][c] != b[i][c]) return false;
      }
    }
    return true;
  }

  /// Indexes of rows whose cells contain every filter, case-insensitive.
  List<int> get _visible => [
    for (var i = 0; i < widget.rows.length; i++)
      if (_matches(widget.rows[i])) i,
  ];

  bool _matches(List<String> row) {
    for (var c = 0; c < _filters.length; c++) {
      final f = _filters[c].trim().toLowerCase();
      if (f.isNotEmpty && !row[c].toLowerCase().contains(f)) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(),
        if (widget.filterCells case final cells?)
          _customFilterRow(cells)
        else if (widget.showFilterRow)
          _filterRow(),
        for (var v = 0; v < visible.length; v++) _row(visible[v], v),
        if (visible.isEmpty && widget.emptyText != null) _emptyRow(),
        if (widget.showFooter)
          _footer(AppLocalizations.of(context), visible.length),
      ],
    );
  }

  Widget _header() => Container(
    key: ReadOnlyGrid.headerKey,
    height: AppSizes.gridHeaderHeight,
    decoration: const BoxDecoration(color: AppColors.primary),
    child: Row(
      children: [
        for (var c = 0; c < widget.columns.length; c++)
          _sized(
            widget.columns[c],
            child: _cell(
              widget.columns[c],
              _headerLabel(widget.columns[c]),
              right: c < widget.columns.length - 1
                  ? const BorderSide(color: AppColors.headerSeparator)
                  : BorderSide.none,
            ),
          ),
      ],
    ),
  );

  Widget _headerLabel(GridColumn column) {
    final label = Text(
      column.label,
      style: AppText.gridHeader,
      overflow: TextOverflow.ellipsis,
    );
    final icon = column.icon;
    if (icon == null) return label;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.s4,
      children: [
        Icon(icon, size: AppSizes.pillIcon, color: AppColors.white),
        Flexible(child: label),
      ],
    );
  }

  Widget _filterRow() => Container(
    key: ReadOnlyGrid.filterRowKey,
    height: AppSizes.gridFilterHeight,
    color: AppColors.white,
    child: Row(
      children: [
        for (var c = 0; c < widget.columns.length; c++)
          _sized(
            widget.columns[c],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
              child: SizedBox(
                height: AppSizes.gridFilterInputHeight,
                child: TextField(
                  style: AppText.gridCell,
                  onChanged: (v) => setState(() {
                    _filters[c] = v;
                    _selected = null;
                  }),
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.s4,
                    ),
                    suffixIcon: Icon(
                      AppIcons.search,
                      size: AppSizes.gridFilterIcon,
                      color: AppColors.muted,
                    ),
                    suffixIconConstraints: BoxConstraints(
                      minWidth: AppSizes.gridFilterInputHeight,
                    ),
                    border: _inputBorder,
                    enabledBorder: _inputBorder,
                    focusedBorder: _inputBorder,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _customFilterRow(List<Widget?> cells) => Container(
    key: ReadOnlyGrid.filterRowKey,
    height: AppSizes.gridFilterHeight,
    color: AppColors.white,
    child: Row(
      children: [
        for (var c = 0; c < widget.columns.length; c++)
          _sized(
            widget.columns[c],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
              child: SizedBox(
                height: AppSizes.gridFilterInputHeight,
                child: c < cells.length ? cells[c] : null,
              ),
            ),
          ),
      ],
    ),
  );

  static const OutlineInputBorder _inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(AppRadii.input)),
    borderSide: BorderSide(color: AppColors.inputBorder),
  );

  Widget _row(int index, int position) {
    final selected =
        (widget.onRowTap == null ? _selected : widget.selectedRow) == index;
    final bg = selected
        ? AppColors.selectedRow
        : position.isOdd
        ? AppColors.zebra
        : AppColors.white;
    final style = selected
        ? AppText.gridCell.copyWith(color: AppColors.white)
        : AppText.gridCell;
    return GestureDetector(
      key: ValueKey('grid-row-$index'),
      behavior: HitTestBehavior.opaque,
      onTap: () => widget.onRowTap == null
          ? setState(() => _selected = index)
          : widget.onRowTap!(index),
      child: Container(
        height: AppSizes.gridRowHeight,
        decoration: BoxDecoration(color: bg),
        child: Row(
          children: [
            for (var c = 0; c < widget.columns.length; c++)
              _sized(
                widget.columns[c],
                child: _cell(
                  widget.columns[c],
                  widget.cellBuilder?.call(index, c) ??
                      Text(
                        widget.rows[index][c],
                        style: widget.columns[c].bold
                            ? style.copyWith(fontWeight: FontWeight.bold)
                            : style,
                        overflow: TextOverflow.ellipsis,
                      ),
                  right: const BorderSide(color: AppColors.gridLine),
                  bottom: const BorderSide(color: AppColors.gridLine),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _emptyRow() => Container(
    key: const ValueKey('grid-empty'),
    height: AppSizes.gridRowHeight,
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
    alignment: Alignment.centerLeft,
    decoration: const BoxDecoration(
      color: AppColors.white,
      border: Border(bottom: BorderSide(color: AppColors.gridLine)),
    ),
    child: Text(widget.emptyText!, style: AppText.gridCell),
  );

  /// A fixed-width column, or a flexible share of what is left.
  Widget _sized(GridColumn column, {required Widget child}) =>
      column.width == null
      ? Expanded(flex: column.flex, child: child)
      : SizedBox(width: column.width, child: child);

  Widget _cell(
    GridColumn column,
    Widget child, {
    BorderSide right = BorderSide.none,
    BorderSide bottom = BorderSide.none,
  }) => Container(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
    alignment: column.alignEnd ? Alignment.centerRight : Alignment.centerLeft,
    foregroundDecoration: BoxDecoration(
      border: Border(right: right, bottom: bottom),
    ),
    child: child,
  );

  Widget _footer(AppLocalizations l10n, int total) => Padding(
    padding: AppSizes.gridFooterPadding,
    child: Row(
      children: [
        const Icon(AppIcons.funnel, color: AppColors.primary),
        const SizedBox(width: AppSpacing.s4),
        Expanded(
          child: Text(
            l10n.gridCreateFilter,
            style: AppText.gridFooter,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        for (final size in ReadOnlyGrid.pageSizes)
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.s4),
            child: size == ReadOnlyGrid.currentPageSize
                ? Container(
                    padding: AppSizes.pageSizeChipPadding,
                    decoration: BoxDecoration(
                      color: AppColors.pageSizeChip,
                      borderRadius: BorderRadius.circular(AppRadii.input),
                    ),
                    child: Text(size.toString(), style: AppText.gridFooter),
                  )
                : Padding(
                    padding: AppSizes.pageSizeChipPadding,
                    child: Text(size.toString(), style: AppText.gridFooter),
                  ),
          ),
        const SizedBox(width: AppSpacing.s16),
        Text(l10n.gridTotalItems(total), style: AppText.gridFooter),
      ],
    ),
  );
}
