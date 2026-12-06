import 'package:flutter/material.dart';

import '../../../app/failure_l10n.dart';
import '../../../application/ports/app_failure.dart';
import '../../../application/ports/parser_profile.dart';
import '../../../application/ports/sales_source.dart';
import '../../../application/use_cases/import_day.dart';
import '../../../l10n/app_localizations.dart';

/// The ARB name of [column].
String salesColumnLabel(AppLocalizations l10n, SalesColumn column) =>
    switch (column) {
      SalesColumn.employeeName => l10n.columnEmployeeName,
      SalesColumn.amount => l10n.columnAmount,
      SalesColumn.date => l10n.columnDate,
      SalesColumn.status => l10n.columnStatus,
      SalesColumn.employeeId => l10n.columnEmployeeId,
      SalesColumn.saleId => l10n.columnSaleId,
    };

/// One header cell found in the top rows of the file.
typedef _HeaderOption = ({String text, String letter, int row});

/// "Sütunları uyğunlaşdır": one dropdown per column, filled only with the
/// headers actually found in the file. Nothing is preselected (no guess).
/// [onSave] validates and saves through `ImportDay`; a refusal is shown
/// here and the dialog stays open.
final class ColumnMappingDialog extends StatefulWidget {
  /// Creates a [ColumnMappingDialog].
  const ColumnMappingDialog({
    required this.layout,
    required this.onSave,
    super.key,
  });

  /// Found headers of the refused file.
  final UnrecognizedLayoutFailure layout;

  /// Saves the mapping; returns the refusal, or `null` on success.
  final Future<AppFailure?> Function(ColumnMapping mapping) onSave;

  @override
  State<ColumnMappingDialog> createState() => _ColumnMappingDialogState();
}

final class _ColumnMappingDialogState extends State<ColumnMappingDialog> {
  final ColumnMapping _mapping = {for (final c in SalesColumn.values) c: null};
  AppFailure? _error;
  bool _saving = false;

  /// Distinct header texts, top row first, left to right.
  List<_HeaderOption> get _options {
    final seen = <String>{};
    final rows = widget.layout.foundHeadersByRow.keys.toList()..sort();
    return [
      for (final row in rows)
        for (final MapEntry(key: letter, value: text)
            in widget.layout.foundHeadersByRow[row]!.entries)
          if (text.trim().isNotEmpty && seen.add(text))
            (text: text, letter: letter, row: row),
    ];
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final error = await widget.onSave(Map.of(_mapping));
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _error = error;
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final options = _options;
    return AlertDialog(
      title: Text(l10n.ratingMapColumns),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.mappingHint),
              const SizedBox(height: 16),
              for (final column in SalesColumn.values) ...[
                DropdownButtonFormField<String?>(
                  key: ValueKey('mapping-${column.name}'),
                  initialValue: _mapping[column],
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: column.isRequired
                        ? l10n.columnRequiredSuffix(
                            salesColumnLabel(l10n, column),
                          )
                        : l10n.columnOptionalSuffix(
                            salesColumnLabel(l10n, column),
                          ),
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    if (!column.isRequired)
                      DropdownMenuItem<String?>(child: Text(l10n.columnNone)),
                    for (final o in options)
                      DropdownMenuItem<String?>(
                        value: o.text,
                        child: Text(
                          l10n.columnHeaderOption(o.text, o.letter, o.row),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) =>
                      setState(() => _mapping[column] = value),
                ),
                const SizedBox(height: 12),
              ],
              if (_error case final error?)
                Text(
                  failureMessage(l10n, error),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(l10n.mappingSave),
        ),
      ],
    );
  }
}
