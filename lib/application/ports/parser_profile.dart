import 'dart:convert';

import 'package:rating_core/rating_core.dart';

import 'app_failure.dart';

/// A column the sales reader can map from the export's header row.
enum SalesColumn {
  /// Employee full name (required).
  employeeName,

  /// Sale amount (required).
  amount,

  /// Sale date (required).
  date,

  /// Sale status (optional; absence needs confirmation).
  status,

  /// Employee code from FinSoft (optional).
  employeeId,

  /// Unique sale or document ID (optional).
  saleId;

  /// Whether a layout without this column is unrecognized.
  bool get isRequired => this == employeeName || this == amount || this == date;
}

/// Supported text date patterns. Patterns are never guessed: `dd/MM` versus
/// `MM/dd` is decided only by what the profile lists.
enum DatePattern {
  /// `2026-12-02`.
  isoYearMonthDay('yyyy-MM-dd'),

  /// `02.12.2026`.
  dayMonthYearDot('dd.MM.yyyy'),

  /// `02/12/2026`.
  dayMonthYearSlash('dd/MM/yyyy');

  const DatePattern(this.pattern);

  /// The pattern text stored in JSON.
  final String pattern;
}

/// Configuration for reading one FinSoft export layout (blueprint "Reading
/// the FinSoft export"). Stored as JSON in versioned `parser_profiles` rows.
///
/// The constructor validates everything and throws [ArgumentError] on bad
/// values; [fromJson] turns the same checks into a [ProfileFailure].
final class ParserProfile {
  /// Creates a validated [ParserProfile].
  ParserProfile({
    this.sheetName,
    this.headerSearchMaxRows = 30,
    this.maxDataRows = 50000,
    required Map<SalesColumn, List<String>> columnAliases,
    required Set<String> approvedStatuses,
    Set<String> excludedStatuses = const <String>{},
    this.decimalSeparator = '.',
    Set<String> thousandsSeparators = const <String>{','},
    Set<String> currencySymbols = const <String>{},
    List<DatePattern> dateFormats = const <DatePattern>[
      DatePattern.isoYearMonthDay,
    ],
    this.excelSerialDates = true,
    this.allowTimeOfDay = false,
    List<String> totalRowLabels = const <String>[],
  }) : columnAliases = Map<SalesColumn, List<String>>.unmodifiable({
         for (final c in SalesColumn.values)
           c: List<String>.unmodifiable(columnAliases[c] ?? const <String>[]),
       }),
       approvedStatuses = Set<String>.unmodifiable(approvedStatuses),
       excludedStatuses = Set<String>.unmodifiable(excludedStatuses),
       thousandsSeparators = Set<String>.unmodifiable(thousandsSeparators),
       currencySymbols = Set<String>.unmodifiable(currencySymbols),
       dateFormats = List<DatePattern>.unmodifiable(dateFormats),
       totalRowLabels = List<String>.unmodifiable(totalRowLabels),
       moneyFormat = MoneyFormat(
         decimalSeparator: decimalSeparator,
         thousandsSeparators: thousandsSeparators,
         currencySymbols: currencySymbols,
       ) {
    _validate();
  }

  /// The profile matching `finsoft_mock_basic.xlsx`. Status words are the
  /// mock `approved` / `cancelled` (A-007); real words, headers and formats
  /// come from the manager's real export, never from code.
  factory ParserProfile.defaultMockProfile() => ParserProfile(
    columnAliases: const <SalesColumn, List<String>>{
      SalesColumn.employeeName: ['Employee'],
      SalesColumn.amount: ['Amount'],
      SalesColumn.date: ['Date'],
      SalesColumn.status: ['Status'],
    },
    approvedStatuses: const <String>{'approved'},
    excludedStatuses: const <String>{'cancelled'},
    currencySymbols: const <String>{'₼'},
    totalRowLabels: const <String>['total', 'cəmi', 'yekun', 'ümumi'],
  );

  /// JSON format version written by [toJson]. Version 1 is the S15 built-in
  /// config (statuses only); missing keys take the mock defaults.
  static const int currentConfigVersion = 2;

  /// Largest accepted [headerSearchMaxRows].
  static const int maxHeaderSearchRows = 100;

  /// Largest accepted [maxDataRows].
  static const int maxDataRowsLimit = 1000000;

  /// Sheet to read; `null` means the first visible sheet.
  final String? sheetName;

  /// Rows searched (from the top) for the header row.
  final int headerSearchMaxRows;

  /// Most rows accepted after the header (blank and total rows included).
  final int maxDataRows;

  /// Header aliases per column (every column present; optional ones may be
  /// empty). Matched with `buildStatusKey` folding.
  final Map<SalesColumn, List<String>> columnAliases;

  /// Status words that are summed (A-007).
  final Set<String> approvedStatuses;

  /// Status words that are counted but never summed (A-007).
  final Set<String> excludedStatuses;

  /// Decimal separator of text amounts.
  final String decimalSeparator;

  /// Thousands separators allowed in text amounts.
  final Set<String> thousandsSeparators;

  /// Currency symbols allowed around text amounts.
  final Set<String> currencySymbols;

  /// Text date patterns, tried in order.
  final List<DatePattern> dateFormats;

  /// Whether numeric date cells are read as Excel serial dates.
  final bool excelSerialDates;

  /// Whether a time of day next to a date is dropped (`false`: refused).
  final bool allowTimeOfDay;

  /// Labels that mark a total or subtotal row.
  final List<String> totalRowLabels;

  /// [MoneyFormat] built from the number format fields.
  final MoneyFormat moneyFormat;

  /// Folded alias keys of [column].
  Set<String> aliasKeys(SalesColumn column) => {
    for (final a in columnAliases[column]!) buildStatusKey(a),
  };

  void _validate() {
    final sheet = sheetName;
    if (sheet != null && sheet.trim().isEmpty) {
      throw ArgumentError.value(sheet, 'sheetName', 'Must not be blank.');
    }
    if (headerSearchMaxRows < 1 || headerSearchMaxRows > maxHeaderSearchRows) {
      throw ArgumentError.value(headerSearchMaxRows, 'headerSearchMaxRows');
    }
    if (maxDataRows < 1 || maxDataRows > maxDataRowsLimit) {
      throw ArgumentError.value(maxDataRows, 'maxDataRows');
    }
    final owner = <String, SalesColumn>{};
    for (final column in SalesColumn.values) {
      final aliases = columnAliases[column]!;
      if (column.isRequired && aliases.isEmpty) {
        throw ArgumentError.value(column.name, 'columnAliases', 'Required.');
      }
      for (final alias in aliases) {
        final key = buildStatusKey(alias);
        if (key.isEmpty) {
          throw ArgumentError.value(alias, 'columnAliases', 'Blank alias.');
        }
        final previous = owner[key];
        if (previous != null && previous != column) {
          // One header cell would match two columns: never guess.
          throw ArgumentError.value(alias, 'columnAliases', 'Shared alias.');
        }
        owner[key] = column;
      }
    }
    // RatingSettings applies the A-007 rules (non-empty approved set, no
    // blank token, no overlap); building one here keeps the rules in one
    // place.
    RatingSettings(
      approvedStatuses: approvedStatuses,
      excludedStatuses: excludedStatuses,
    );
    if (dateFormats.isEmpty && !excelSerialDates) {
      throw ArgumentError.value(dateFormats, 'dateFormats', 'No date source.');
    }
    if (dateFormats.toSet().length != dateFormats.length) {
      throw ArgumentError.value(dateFormats, 'dateFormats', 'Duplicate.');
    }
    for (final label in totalRowLabels) {
      if (buildStatusKey(label).isEmpty) {
        throw ArgumentError.value(label, 'totalRowLabels', 'Blank label.');
      }
    }
  }

  /// JSON object for `parser_profiles.config_json`.
  Map<String, Object?> toJson() => <String, Object?>{
    'configVersion': currentConfigVersion,
    'sheetName': sheetName,
    'headerSearchMaxRows': headerSearchMaxRows,
    'maxDataRows': maxDataRows,
    'columnAliases': <String, Object?>{
      for (final c in SalesColumn.values) c.name: columnAliases[c],
    },
    'approvedStatuses': approvedStatuses.toList(),
    'excludedStatuses': excludedStatuses.toList(),
    'numberFormat': <String, Object?>{
      'decimalSeparator': decimalSeparator,
      'thousandsSeparators': thousandsSeparators.toList(),
      'currencySymbols': currencySymbols.toList(),
    },
    'dateFormats': <String, Object?>{
      'patterns': [for (final d in dateFormats) d.pattern],
      'excelSerial': excelSerialDates,
      'allowTimeOfDay': allowTimeOfDay,
    },
    'totalRowLabels': totalRowLabels,
  };

  /// Parses [text] as JSON, then [fromJson].
  static Result<ParserProfile, ProfileFailure> fromJsonString(String text) {
    final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      return _invalid('json_syntax');
    }
    return fromJson(decoded);
  }

  /// Builds a profile from a decoded JSON object. Missing keys take the
  /// [defaultMockProfile] values; unknown keys, wrong types and invalid
  /// values fail with `invalidConfigJson` and a `detailCode` naming the key.
  static Result<ParserProfile, ProfileFailure> fromJson(Object? json) {
    try {
      return Ok(_fromJson(json));
    } on _ConfigError catch (e) {
      return _invalid(e.key);
    } on ArgumentError catch (e) {
      return _invalid('invalid_${e.name ?? 'value'}');
    }
  }

  static Err<ParserProfile, ProfileFailure> _invalid(String detail) => Err(
    ProfileFailure(
      code: ProfileFailureCode.invalidConfigJson,
      detailCode: detail,
    ),
  );

  static const Set<String> _topKeys = {
    'configVersion',
    'sheetName',
    'headerSearchMaxRows',
    'maxDataRows',
    'columnAliases',
    'approvedStatuses',
    'excludedStatuses',
    'numberFormat',
    'dateFormats',
    'totalRowLabels',
  };

  static ParserProfile _fromJson(Object? json) {
    final root = _object(json, 'root', _topKeys);
    final version = root['configVersion'];
    if (version is! int || version < 1 || version > currentConfigVersion) {
      throw const _ConfigError('configVersion');
    }
    final d = ParserProfile.defaultMockProfile();

    Map<SalesColumn, List<String>> aliases = d.columnAliases;
    if (root.containsKey('columnAliases')) {
      final raw = _object(root['columnAliases'], 'columnAliases', {
        for (final c in SalesColumn.values) c.name,
      });
      aliases = {
        for (final c in SalesColumn.values)
          c: raw.containsKey(c.name)
              ? _strings(raw[c.name], 'columnAliases.${c.name}')
              : const <String>[],
      };
    }

    var decimal = d.decimalSeparator;
    var thousands = d.thousandsSeparators;
    var currency = d.currencySymbols;
    if (root.containsKey('numberFormat')) {
      final raw = _object(root['numberFormat'], 'numberFormat', const {
        'decimalSeparator',
        'thousandsSeparators',
        'currencySymbols',
      });
      if (raw.containsKey('decimalSeparator')) {
        decimal = _string(raw['decimalSeparator'], 'decimalSeparator');
      }
      if (raw.containsKey('thousandsSeparators')) {
        thousands = _strings(
          raw['thousandsSeparators'],
          'thousandsSeparators',
        ).toSet();
      }
      if (raw.containsKey('currencySymbols')) {
        currency = _strings(raw['currencySymbols'], 'currencySymbols').toSet();
      }
    }

    var patterns = d.dateFormats;
    var serial = d.excelSerialDates;
    var timeOfDay = d.allowTimeOfDay;
    if (root.containsKey('dateFormats')) {
      final raw = _object(root['dateFormats'], 'dateFormats', const {
        'patterns',
        'excelSerial',
        'allowTimeOfDay',
      });
      if (raw.containsKey('patterns')) {
        patterns = [
          for (final text in _strings(raw['patterns'], 'dateFormats.patterns'))
            DatePattern.values.firstWhere(
              (p) => p.pattern == text,
              orElse: () => throw const _ConfigError('dateFormats.patterns'),
            ),
        ];
      }
      if (raw.containsKey('excelSerial')) {
        serial = _bool(raw['excelSerial'], 'dateFormats.excelSerial');
      }
      if (raw.containsKey('allowTimeOfDay')) {
        timeOfDay = _bool(raw['allowTimeOfDay'], 'dateFormats.allowTimeOfDay');
      }
    }

    String? sheet = d.sheetName;
    if (root.containsKey('sheetName') && root['sheetName'] != null) {
      sheet = _string(root['sheetName'], 'sheetName');
    }

    return ParserProfile(
      sheetName: sheet,
      headerSearchMaxRows: root.containsKey('headerSearchMaxRows')
          ? _int(root['headerSearchMaxRows'], 'headerSearchMaxRows')
          : d.headerSearchMaxRows,
      maxDataRows: root.containsKey('maxDataRows')
          ? _int(root['maxDataRows'], 'maxDataRows')
          : d.maxDataRows,
      columnAliases: aliases,
      approvedStatuses: root.containsKey('approvedStatuses')
          ? _strings(root['approvedStatuses'], 'approvedStatuses').toSet()
          : d.approvedStatuses,
      excludedStatuses: root.containsKey('excludedStatuses')
          ? _strings(root['excludedStatuses'], 'excludedStatuses').toSet()
          : d.excludedStatuses,
      decimalSeparator: decimal,
      thousandsSeparators: thousands,
      currencySymbols: currency,
      dateFormats: patterns,
      excelSerialDates: serial,
      allowTimeOfDay: timeOfDay,
      totalRowLabels: root.containsKey('totalRowLabels')
          ? _strings(root['totalRowLabels'], 'totalRowLabels')
          : d.totalRowLabels,
    );
  }

  static Map<String, Object?> _object(
    Object? value,
    String key,
    Set<String> allowed,
  ) {
    if (value is! Map<String, Object?>) throw _ConfigError(key);
    for (final k in value.keys) {
      if (!allowed.contains(k)) throw _ConfigError('unknown_key:$k');
    }
    return value;
  }

  static List<String> _strings(Object? value, String key) {
    if (value is! List<Object?>) throw _ConfigError(key);
    return [for (final v in value) _string(v, key)];
  }

  static String _string(Object? value, String key) =>
      value is String ? value : throw _ConfigError(key);

  static int _int(Object? value, String key) =>
      value is int ? value : throw _ConfigError(key);

  static bool _bool(Object? value, String key) =>
      value is bool ? value : throw _ConfigError(key);
}

/// Internal control flow for [ParserProfile.fromJson].
final class _ConfigError implements Exception {
  const _ConfigError(this.key);
  final String key;
}
