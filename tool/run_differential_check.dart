import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:rating_core/rating_core.dart';

/// Default number of deterministic datasets generated for the M1 differential
/// check.
const int defaultDifferentialDatasetCount = 1000;

/// Fixed seed used to generate deterministic differential test datasets.
const int defaultDifferentialSeed = 42;

/// Serializable single ranked employee row used for Dart-vs-Python parity
/// comparisons.
final class DifferentialRankedRow {
  /// Creates a [DifferentialRankedRow].
  const DifferentialRankedRow({
    required this.rank,
    required this.employeeId,
    required this.displayName,
    required this.totalMinor,
    required this.approvedRowCount,
    required this.isActive,
  });

  /// Converts a core [RankedEmployeeRow] into a [DifferentialRankedRow].
  factory DifferentialRankedRow.fromCore(RankedEmployeeRow row) {
    return DifferentialRankedRow(
      rank: row.rank,
      employeeId: row.employeeId,
      displayName: row.displayName,
      totalMinor: row.total.minorUnits,
      approvedRowCount: row.approvedRowCount,
      isActive: row.isActive,
    );
  }

  /// Parses a [DifferentialRankedRow] from decoded JSON.
  factory DifferentialRankedRow.fromJson(Map<String, Object?> json) {
    return DifferentialRankedRow(
      rank: json['rank']! as int,
      employeeId: json['employeeId']! as String,
      displayName: json['displayName']! as String,
      totalMinor: json['totalMinor']! as int,
      approvedRowCount: json['approvedRowCount']! as int,
      isActive: json['isActive']! as bool,
    );
  }

  /// 1-based competition rank.
  final int rank;

  /// Roster employee ID.
  final String employeeId;

  /// Roster display spelling.
  final String displayName;

  /// Exact integer minor-unit total.
  final int totalMinor;

  /// Count of approved input rows summed for this employee.
  final int approvedRowCount;

  /// Whether the employee is active in the roster.
  final bool isActive;

  /// Returns a copy with optional field overrides (used for self-test
  /// perturbation).
  DifferentialRankedRow copyWith({int? rank, int? totalMinor}) {
    return DifferentialRankedRow(
      rank: rank ?? this.rank,
      employeeId: employeeId,
      displayName: displayName,
      totalMinor: totalMinor ?? this.totalMinor,
      approvedRowCount: approvedRowCount,
      isActive: isActive,
    );
  }
}

/// Serializable dataset-level outcome compared between `rating_core` and
/// `tool/reference_check.py`.
final class DifferentialOutcome {
  /// Creates a [DifferentialOutcome].
  DifferentialOutcome({
    required this.datasetId,
    required this.canExport,
    required this.grandTotalMinor,
    required this.rowAccounting,
    required Map<String, int> statusExclusionCounts,
    required List<String> blockingIssueCodes,
    required List<DifferentialRankedRow> rankedRows,
  }) : statusExclusionCounts = Map<String, int>.unmodifiable(
         statusExclusionCounts,
       ),
       blockingIssueCodes = List<String>.unmodifiable(blockingIssueCodes),
       rankedRows = List<DifferentialRankedRow>.unmodifiable(rankedRows);

  /// Evaluates [dataset] through `rating_core` (`buildRanking` and
  /// `validateDay` for row accounting when blocked) and captures its outcome.
  factory DifferentialOutcome.fromCore(
    String datasetId,
    RankingResult result,
    RowAccounting rowAccounting,
  ) {
    final grandTotal = Money.sum(result.rankedRows.map((row) => row.total));
    final blockingCodes = <String>[
      for (final issue in result.issues)
        if (issue.severity == IssueSeverity.blocking) issue.code.name,
    ];
    final rows = <DifferentialRankedRow>[
      for (final row in result.rankedRows) DifferentialRankedRow.fromCore(row),
    ];

    return DifferentialOutcome(
      datasetId: datasetId,
      canExport: result.canExport,
      grandTotalMinor: grandTotal.minorUnits,
      rowAccounting: rowAccounting,
      statusExclusionCounts: result.statusExclusionCounts,
      blockingIssueCodes: blockingCodes,
      rankedRows: rows,
    );
  }

  /// Parses a [DifferentialOutcome] from the JSON emitted by
  /// `tool/reference_check.py`.
  factory DifferentialOutcome.fromJson(Map<String, Object?> json) {
    final accountingJson = json['rowAccounting']! as Map<String, Object?>;
    final statusJson = json['statusExclusionCounts']! as Map<String, Object?>;
    final codesJson = json['blockingIssueCodes']! as List<Object?>;
    final rowsJson = json['rankedRows']! as List<Object?>;

    return DifferentialOutcome(
      datasetId: json['datasetId']! as String,
      canExport: json['canExport']! as bool,
      grandTotalMinor: json['grandTotalMinor']! as int,
      rowAccounting: RowAccounting(
        rowsRead: accountingJson['rowsRead']! as int,
        approvedCount: accountingJson['approvedCount']! as int,
        excludedStatusCount: accountingJson['excludedStatusCount']! as int,
        excludedDateCount: accountingJson['excludedDateCount']! as int,
        blankCount: accountingJson['blankCount']! as int,
        rejectedCount: accountingJson['rejectedCount']! as int,
        userExcludedCount: accountingJson['userExcludedCount']! as int,
        totalRowCount: accountingJson['totalRowCount']! as int,
      ),
      statusExclusionCounts: <String, int>{
        for (final entry in statusJson.entries) entry.key: entry.value! as int,
      },
      blockingIssueCodes: <String>[
        for (final item in codesJson) item! as String,
      ],
      rankedRows: <DifferentialRankedRow>[
        for (final item in rowsJson)
          DifferentialRankedRow.fromJson(item! as Map<String, Object?>),
      ],
    );
  }

  /// Unique identifier of the evaluated dataset.
  final String datasetId;

  /// Whether export is permitted.
  final bool canExport;

  /// Sum of ranked employee totals in minor units.
  final int grandTotalMinor;

  /// Complete row partition summary.
  final RowAccounting rowAccounting;

  /// Counts of rows excluded per non-approved status token.
  final Map<String, int> statusExclusionCounts;

  /// Blocking issue codes emitted for the run.
  final List<String> blockingIssueCodes;

  /// Ranked employee rows (empty when blocked).
  final List<DifferentialRankedRow> rankedRows;

  /// Returns a copy with optional field overrides (used for negative
  /// self-testing).
  DifferentialOutcome copyWith({
    bool? canExport,
    int? grandTotalMinor,
    RowAccounting? rowAccounting,
    Map<String, int>? statusExclusionCounts,
    List<String>? blockingIssueCodes,
    List<DifferentialRankedRow>? rankedRows,
  }) {
    return DifferentialOutcome(
      datasetId: datasetId,
      canExport: canExport ?? this.canExport,
      grandTotalMinor: grandTotalMinor ?? this.grandTotalMinor,
      rowAccounting: rowAccounting ?? this.rowAccounting,
      statusExclusionCounts:
          statusExclusionCounts ?? this.statusExclusionCounts,
      blockingIssueCodes: blockingIssueCodes ?? this.blockingIssueCodes,
      rankedRows: rankedRows ?? this.rankedRows,
    );
  }
}

/// Complete differential test case sent to both `rating_core` and the Python
/// oracle.
final class DifferentialDataset {
  /// Creates a [DifferentialDataset].
  const DifferentialDataset({
    required this.datasetId,
    required this.roster,
    required this.settings,
    required this.dayInput,
  });

  /// Unique dataset identifier.
  final String datasetId;

  /// Employee and alias snapshot.
  final RosterSnapshot roster;

  /// Settings and operator resolutions.
  final RatingSettings settings;

  /// Input sales rows and workbook flags.
  final DayInput dayInput;

  /// Serializes this dataset to JSON compatible with `tool/reference_check.py`.
  Map<String, Object?> toJson() {
    return <String, Object?>{
      'datasetId': datasetId,
      'roster': <String, Object?>{
        'employees': <Map<String, Object?>>[
          for (final emp in roster.employees)
            <String, Object?>{
              'id': emp.id,
              'fullName': emp.fullName,
              'externalId': emp.externalId,
              'isActive': emp.isActive,
            },
        ],
        'aliases': <Map<String, Object?>>[
          for (final alias in roster.aliases)
            <String, Object?>{
              'id': alias.id,
              'employeeId': alias.employeeId,
              'aliasName': alias.aliasName,
            },
        ],
      },
      'settings': <String, Object?>{
        'approvedStatuses': rosterApprovedStatuses(settings),
        'excludedStatuses': settings.excludedStatuses.toList()..sort(),
        'fileTotalScope': settings.fileTotalScope.name,
        'perRowCeilingMinor': settings.perRowCeiling.minorUnits,
        'flagZeroAmounts': settings.flagZeroAmounts,
        'tieBreakerMode': settings.tieBreakerMode.name,
        'allowZeroSaleActiveEmployees': settings.allowZeroSaleActiveEmployees,
        'resolutions': <String, Object?>{
          for (final entry in settings.resolutions.entries)
            entry.key: <String, Object?>{
              'issueId': entry.value.issueId,
              'confirmed': entry.value.confirmed,
              'reason': entry.value.reason,
              'mappedEmployeeId': entry.value.mappedEmployeeId,
              'saveAlias': entry.value.saveAlias,
              'excludeRow': entry.value.excludeRow,
            },
        },
      },
      'dayInput': <String, Object?>{
        'selectedDate': dayInput.selectedDate?.toIsoString(),
        'structuralFlags': <String, Object?>{
          'hiddenSheets': dayInput.structuralFlags.hiddenSheets,
          'hiddenRows': dayInput.structuralFlags.hiddenRows,
          'hiddenColumns': dayInput.structuralFlags.hiddenColumns,
          'activeFilters': dayInput.structuralFlags.activeFilters,
          'mergedCellsInData': dayInput.structuralFlags.mergedCellsInData,
          'missingStatusColumn': dayInput.structuralFlags.missingStatusColumn,
        },
        'rows': <Map<String, Object?>>[
          for (final row in dayInput.rows)
            <String, Object?>{
              'rowIndex': row.rowIndex,
              'location': <String, Object?>{
                'sheet': row.location.sheet,
                'row': row.location.row,
                'column': row.location.column,
              },
              'kind': row.kind.name,
              'date': row.date?.toIsoString(),
              'rawDateText': row.rawDateText,
              'employeeName': row.employeeName,
              'employeeExternalId': row.employeeExternalId,
              'saleId': row.saleId,
              'status': row.status,
              'amountMinor': row.amount?.minorUnits,
              'parseFailureCode': row.parseFailureCode?.name,
              'hasUncachedFormula': row.hasUncachedFormula,
            },
        ],
      },
    };
  }

  static List<String> rosterApprovedStatuses(RatingSettings settings) {
    final list = settings.approvedStatuses.toList()..sort();
    return list;
  }
}

/// Evaluates [dataset] through `rating_core` and returns a [DifferentialOutcome].
DifferentialOutcome evaluateCoreDataset(DifferentialDataset dataset) {
  final validated = validateDay(
    dataset.dayInput,
    dataset.roster,
    dataset.settings,
  );
  final result = buildRanking(
    dataset.dayInput,
    dataset.roster,
    dataset.settings,
  );
  final accounting =
      result.reconciliation?.rowAccounting ?? validated.rowAccounting;
  return DifferentialOutcome.fromCore(dataset.datasetId, result, accounting);
}

/// Compares a single [expected] outcome against [actual], returning `null` when
/// every field matches or a human-readable mismatch description otherwise.
String? compareDatasetOutcome(
  DifferentialOutcome expected,
  DifferentialOutcome actual,
) {
  if (expected.datasetId != actual.datasetId) {
    return 'Dataset ID mismatch: expected "${expected.datasetId}", '
        'got "${actual.datasetId}".';
  }
  if (expected.canExport != actual.canExport) {
    return '[${expected.datasetId}] canExport mismatch: '
        'expected ${expected.canExport}, got ${actual.canExport}.';
  }
  if (expected.grandTotalMinor != actual.grandTotalMinor) {
    return '[${expected.datasetId}] grandTotalMinor mismatch: '
        'expected ${expected.grandTotalMinor}, got ${actual.grandTotalMinor}.';
  }

  final accountingDiff = _compareRowAccounting(
    expected.datasetId,
    expected.rowAccounting,
    actual.rowAccounting,
  );
  if (accountingDiff != null) {
    return accountingDiff;
  }

  if (!_mapsEqual(
    expected.statusExclusionCounts,
    actual.statusExclusionCounts,
  )) {
    return '[${expected.datasetId}] statusExclusionCounts mismatch: '
        'expected ${expected.statusExclusionCounts}, '
        'got ${actual.statusExclusionCounts}.';
  }

  if (!_stringListsEqual(
    expected.blockingIssueCodes,
    actual.blockingIssueCodes,
  )) {
    return '[${expected.datasetId}] blockingIssueCodes mismatch: '
        'expected ${expected.blockingIssueCodes}, '
        'got ${actual.blockingIssueCodes}.';
  }

  if (expected.rankedRows.length != actual.rankedRows.length) {
    return '[${expected.datasetId}] rankedRows length mismatch: '
        'expected ${expected.rankedRows.length}, '
        'got ${actual.rankedRows.length}.';
  }

  for (var i = 0; i < expected.rankedRows.length; i++) {
    final expRow = expected.rankedRows[i];
    final actRow = actual.rankedRows[i];
    if (expRow.rank != actRow.rank ||
        expRow.employeeId != actRow.employeeId ||
        expRow.displayName != actRow.displayName ||
        expRow.totalMinor != actRow.totalMinor ||
        expRow.approvedRowCount != actRow.approvedRowCount ||
        expRow.isActive != actRow.isActive) {
      return '[${expected.datasetId}] rankedRows[$i] mismatch: '
          'expected (rank=${expRow.rank}, id=${expRow.employeeId}, '
          'name=${expRow.displayName}, total=${expRow.totalMinor}, '
          'count=${expRow.approvedRowCount}, active=${expRow.isActive}), '
          'got (rank=${actRow.rank}, id=${actRow.employeeId}, '
          'name=${actRow.displayName}, total=${actRow.totalMinor}, '
          'count=${actRow.approvedRowCount}, active=${actRow.isActive}).';
    }
  }

  return null;
}

/// Compares all [expected] outcomes against [actual] outcomes in order.
String? compareAllOutcomes(
  List<DifferentialOutcome> expected,
  List<DifferentialOutcome> actual,
) {
  if (expected.length != actual.length) {
    return 'Dataset count mismatch: expected ${expected.length}, '
        'got ${actual.length}.';
  }
  for (var i = 0; i < expected.length; i++) {
    final diff = compareDatasetOutcome(expected[i], actual[i]);
    if (diff != null) {
      return diff;
    }
  }
  return null;
}

/// Returns a perturbed copy of [outcome] differing by +1 minor unit.
DifferentialOutcome perturbOutcomeMinorUnit(DifferentialOutcome outcome) {
  if (outcome.rankedRows.isEmpty) {
    return outcome.copyWith(grandTotalMinor: outcome.grandTotalMinor + 1);
  }
  final updatedRows = <DifferentialRankedRow>[
    outcome.rankedRows.first.copyWith(
      totalMinor: outcome.rankedRows.first.totalMinor + 1,
    ),
    ...outcome.rankedRows.skip(1),
  ];
  return outcome.copyWith(
    grandTotalMinor: outcome.grandTotalMinor + 1,
    rankedRows: updatedRows,
  );
}

/// Returns a perturbed copy of [outcome] differing by +1 rank on the first
/// ranked row (or flipping `canExport` when `rankedRows` is empty).
DifferentialOutcome perturbOutcomeRank(DifferentialOutcome outcome) {
  if (outcome.rankedRows.isEmpty) {
    return outcome.copyWith(canExport: !outcome.canExport);
  }
  final updatedRows = <DifferentialRankedRow>[
    outcome.rankedRows.first.copyWith(rank: outcome.rankedRows.first.rank + 1),
    ...outcome.rankedRows.skip(1),
  ];
  return outcome.copyWith(rankedRows: updatedRows);
}

/// Runs a negative self-test verifying that a 1-minor-unit and a 1-rank
/// perturbation are both rejected by [compareAllOutcomes].
bool runPerturbationSelfTest() {
  final sampleDatasets = generateDifferentialDatasets(count: 10);
  final baseline = <DifferentialOutcome>[
    for (final ds in sampleDatasets) evaluateCoreDataset(ds),
  ];
  final targetIdx = baseline.indexWhere((o) => o.rankedRows.isNotEmpty);
  if (targetIdx < 0) {
    return false;
  }

  final minorPerturbed = List<DifferentialOutcome>.of(baseline);
  minorPerturbed[targetIdx] = perturbOutcomeMinorUnit(baseline[targetIdx]);
  final minorDiff = compareAllOutcomes(baseline, minorPerturbed);
  if (minorDiff == null) {
    return false;
  }

  final rankPerturbed = List<DifferentialOutcome>.of(baseline);
  rankPerturbed[targetIdx] = perturbOutcomeRank(baseline[targetIdx]);
  final rankDiff = compareAllOutcomes(baseline, rankPerturbed);
  if (rankDiff == null) {
    return false;
  }

  return true;
}

String? _compareRowAccounting(
  String datasetId,
  RowAccounting expected,
  RowAccounting actual,
) {
  if (expected.rowsRead != actual.rowsRead ||
      expected.approvedCount != actual.approvedCount ||
      expected.excludedStatusCount != actual.excludedStatusCount ||
      expected.excludedDateCount != actual.excludedDateCount ||
      expected.blankCount != actual.blankCount ||
      expected.rejectedCount != actual.rejectedCount ||
      expected.userExcludedCount != actual.userExcludedCount ||
      expected.totalRowCount != actual.totalRowCount) {
    return '[$datasetId] rowAccounting mismatch: '
        'expected (read=${expected.rowsRead}, approved=${expected.approvedCount}, '
        'exStatus=${expected.excludedStatusCount}, '
        'exDate=${expected.excludedDateCount}, blank=${expected.blankCount}, '
        'rejected=${expected.rejectedCount}, '
        'userEx=${expected.userExcludedCount}, '
        'total=${expected.totalRowCount}), '
        'got (read=${actual.rowsRead}, approved=${actual.approvedCount}, '
        'exStatus=${actual.excludedStatusCount}, '
        'exDate=${actual.excludedDateCount}, blank=${actual.blankCount}, '
        'rejected=${actual.rejectedCount}, '
        'userEx=${actual.userExcludedCount}, total=${actual.totalRowCount}).';
  }
  return null;
}

bool _mapsEqual(Map<String, int> a, Map<String, int> b) {
  if (a.length != b.length) {
    return false;
  }
  for (final entry in a.entries) {
    if (b[entry.key] != entry.value) {
      return false;
    }
  }
  return true;
}

bool _stringListsEqual(List<String> a, List<String> b) {
  if (a.length != b.length) {
    return false;
  }
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) {
      return false;
    }
  }
  return true;
}

const List<({String name, String alias, String externalId})> _mockRosterPool =
    <({String name, String alias, String externalId})>[
      (name: 'Nigar Əliyeva', alias: 'N. Əliyeva', externalId: 'FS-101'),
      (name: 'Elçin Hüseynov', alias: 'E. Hüseynov', externalId: 'FS-102'),
      (name: 'Günel Qasımova', alias: 'G. Qasımova', externalId: 'FS-103'),
      (name: 'İlkin Rzayev', alias: 'ILKIN RZAYEV', externalId: 'FS-104'),
      (name: 'Aysel Məmmədova', alias: 'Aysel M.', externalId: 'FS-105'),
      (name: 'Tural Quliyev', alias: 'T. Quliyev', externalId: 'FS-106'),
      (name: 'Çinarə Babayeva', alias: 'Ç. Babayeva', externalId: 'FS-107'),
      (name: 'Ramin Əhmədov', alias: 'R. Əhmədov', externalId: 'FS-108'),
      (name: 'Şəfa Nəbiyeva', alias: 'Ş. Nəbiyeva', externalId: 'FS-109'),
      (name: 'Ülvi Cəfərov', alias: 'Ü. Cəfərov', externalId: 'FS-110'),
      (
        name: 'Leyla İsgəndərova',
        alias: 'L. İsgəndərova',
        externalId: 'FS-111',
      ),
      (name: 'Orxan Həsənli', alias: 'O. Həsənli', externalId: 'FS-112'),
      (name: 'Ismayıl Kərimov', alias: 'I. Kərimov', externalId: 'FS-113'),
      (name: 'İsmayıl Qədirov', alias: 'İ. Qədirov', externalId: 'FS-114'),
      (name: 'Səbinə Vəliyeva', alias: 'S. Vəliyeva', externalId: 'FS-115'),
      (name: 'Zəhra Orucova', alias: 'Z. Orucova', externalId: 'FS-116'),
      (name: 'Ömər Nəsirov', alias: 'Ö. Nəsirov', externalId: 'FS-117'),
      (name: 'Oktay Məlikov', alias: 'O. Məlikov', externalId: 'FS-118'),
    ];

const List<String> _approvedTokens = <String>[
  'Approved',
  '  approved ',
  'Confirmed',
];

const List<String> _excludedTokens = <String>[
  'Cancelled',
  'Pending',
  'Rejected',
  'Draft',
];

/// Azerbaijani status spellings that must all fold onto configured tokens
/// (S14A F1): four forms of `təsdiqlənib` and one of `ləğv edilib`.
const List<String> _azerbaijaniStatusTokens = <String>[
  'TƏSDİQLƏNİB',
  'Təsdiqlənib',
  ' təsdiqlənib ',
  'TƏSDIQLƏNIB',
  'LƏĞV EDİLİB',
];

/// Number of scenario buckets cycled by [generateDifferentialDatasets].
/// Buckets 16-23 were added in S14A for the audit fixes F1-F8.
const int _scenarioBucketCount = 24;

/// Generates [count] deterministic synthetic [DifferentialDataset] cases
/// driven by [seed] covering exportable runs, ties, collation edge cases,
/// zero-sale active/inactive employees, aliases, structural flags, operator
/// confirmations/exclusions, total rows, and blocking failure scenarios.
///
/// S14A buckets: 16 uppercase Azerbaijani statuses, 17 unknown/blank
/// statuses, 18 empty-reason mappings, 19 ambiguous matches (duplicate
/// external IDs and name/alias collisions), 20 wrong selected date or no
/// approved rows, 21 duplicate row indices, 22 negative employee totals,
/// 23 the `allDetailRows` file total scope.
List<DifferentialDataset> generateDifferentialDatasets({
  int count = defaultDifferentialDatasetCount,
  int seed = defaultDifferentialSeed,
}) {
  final rng = Random(seed);
  final runDate = LocalDate(2026, 12, 2);
  final altDate = LocalDate(2026, 12, 1);
  final thirdDate = LocalDate(2026, 12, 3);
  final emptyDate = LocalDate(2026, 12, 9);
  final datasets = <DifferentialDataset>[];

  for (var i = 0; i < count; i++) {
    final datasetId = 'ds_${(i + 1).toString().padLeft(4, '0')}';
    final rosterSize = 3 + rng.nextInt(_mockRosterPool.length - 2);
    final employees = <Employee>[];
    final aliases = <EmployeeAlias>[];

    // Ensure at least one active employee in each roster.
    for (var j = 0; j < rosterSize; j++) {
      final spec = _mockRosterPool[j];
      final isActive = j == 0 ? true : rng.nextInt(10) != 0;
      final useExtId = rng.nextInt(3) == 0;
      employees.add(
        Employee(
          id: 'emp_${j + 1}',
          fullName: spec.name,
          externalId: useExtId ? spec.externalId : null,
          isActive: isActive,
        ),
      );
      if (j > 0 && rng.nextBool()) {
        aliases.add(
          EmployeeAlias(
            id: 'al_${j + 1}',
            employeeId: 'emp_${j + 1}',
            aliasName: spec.alias,
          ),
        );
      }
    }

    final scenarioBucket = i % _scenarioBucketCount;
    final excludedStatuses = <String>{
      'cancelled',
      'pending',
      'rejected',
      'draft',
      'ləğv edilib',
    };

    // Bucket 19: two employees share an external ID (row-level ambiguity
    // that a mapping or exclusion can clear) and, sometimes, a name/alias
    // collision (roster-level ambiguity that always blocks).
    if (scenarioBucket == 19 && employees.length >= 3) {
      for (var k = 0; k < 2; k++) {
        final e = employees[k];
        employees[k] = Employee(
          id: e.id,
          fullName: e.fullName,
          externalId: 'FS-DUP',
          isActive: e.isActive,
        );
      }
      if (rng.nextInt(3) == 0) {
        aliases.add(
          EmployeeAlias(
            id: 'al_collide',
            employeeId: employees[1].id,
            aliasName: employees[2].fullName.toUpperCase(),
          ),
        );
      }
    }

    // Occasionally inject roster-level ambiguity (duplicate nameKey or
    // multi-target alias) on bucket 15.
    if (scenarioBucket == 15 && rng.nextBool() && employees.length >= 2) {
      employees.add(
        Employee(
          id: 'emp_dup_name',
          fullName: employees.first.fullName.toUpperCase(),
          isActive: true,
        ),
      );
    }

    final roster = RosterSnapshot(employees: employees, aliases: aliases);
    final allowZeroSaleActive = rng.nextInt(4) != 0;
    final flagZeroAmounts = rng.nextBool();
    final ceilingMinor = rng.nextBool() ? 10000000 : 250000;
    final missingStatusColumn = scenarioBucket == 12 && rng.nextBool();
    final includeSelectedDate = scenarioBucket != 10;
    // Bucket 20: either a selected date with no rows, or no approved rows.
    final selectEmptyDate = scenarioBucket == 20 && rng.nextBool();
    final forceExcludedStatus = scenarioBucket == 20 && !selectEmptyDate;
    final fileTotalScope = scenarioBucket == 23
        ? FileTotalScope.allDetailRows
        : FileTotalScope.approvedPlusUserExcluded;

    final rows = <RawSaleRow>[];
    final resolutions = <String, IssueResolution>{};

    if (scenarioBucket == 14) {
      // Empty data file (either zero rows or blank rows only).
      if (rng.nextBool()) {
        rows.add(
          RawSaleRow(
            rowIndex: 2,
            location: CellLocation(sheet: 'Satış', row: 2),
            kind: RowKind.blank,
          ),
        );
      }
      if (rng.nextBool()) {
        resolutions['emptyDataFile:global'] = IssueResolution(
          issueId: 'emptyDataFile:global',
          confirmed: true,
          reason: 'Zero sales day confirmed',
        );
      }
    } else {
      final rowCount = 1 + rng.nextInt(18);
      var currentRowIndex = 2;
      var runningExpectedTotal = 0;

      // Force explicit tie pairs on bucket 1 (including I/ı vs İ/i & Ə/E).
      if (scenarioBucket == 1 && employees.length >= 3) {
        const tiedAmount = 150050;
        for (var k = 0; k < 2; k++) {
          final emp = employees[k];
          rows.add(
            RawSaleRow(
              rowIndex: currentRowIndex,
              location: CellLocation(
                sheet: 'Satış',
                row: currentRowIndex,
                column: 'Amount',
              ),
              kind: RowKind.data,
              date: runDate,
              employeeName: emp.fullName,
              status: 'Approved',
              amount: Money.fromMinorUnits(tiedAmount),
              saleId: 'T-${i}_$k',
            ),
          );
          runningExpectedTotal += tiedAmount;
          currentRowIndex++;
        }
      }

      for (var r = 0; r < rowCount; r++) {
        final rowIndex = currentRowIndex++;
        final location = CellLocation(
          sheet: 'Satış',
          row: rowIndex,
          column: 'Amount',
        );

        // Blank rows.
        if (rng.nextInt(15) == 0) {
          rows.add(
            RawSaleRow(
              rowIndex: rowIndex,
              location: location,
              kind: RowKind.blank,
            ),
          );
          continue;
        }

        // Invalid structure / unparseable / uncached formula on bucket 13.
        if (scenarioBucket == 13 && r == 0) {
          final mode = rng.nextInt(4);
          rows.add(
            RawSaleRow(
              rowIndex: rowIndex,
              location: location,
              kind: mode == 0 ? RowKind.invalidStructure : RowKind.data,
              date: mode == 1 ? null : runDate,
              rawDateText: mode == 1 ? 'bad-date' : null,
              employeeName: employees.first.fullName,
              status: 'Approved',
              amount: mode == 2 ? null : Money.fromMinorUnits(10000),
              parseFailureCode: mode == 2
                  ? MoneyParseFailureCode.invalidCharacter
                  : null,
              hasUncachedFormula: mode == 3,
            ),
          );
          continue;
        }

        final emp = employees[rng.nextInt(employees.length)];
        final rowDate = (scenarioBucket == 10 && r == 0)
            ? altDate
            : (rng.nextInt(8) == 0
                  ? (rng.nextBool() ? altDate : thirdDate)
                  : runDate);
        var isApprovedStatus = rng.nextInt(5) != 0;
        String? status = isApprovedStatus
            ? _approvedTokens[rng.nextInt(_approvedTokens.length)]
            : _excludedTokens[rng.nextInt(_excludedTokens.length)];
        if (scenarioBucket == 16) {
          final token =
              _azerbaijaniStatusTokens[rng.nextInt(
                _azerbaijaniStatusTokens.length,
              )];
          isApprovedStatus = token != 'LƏĞV EDİLİB';
          status = token;
          if (r == 0 && rng.nextBool()) {
            // Different spelling: must stay an unknown status.
            status = 'Tesdiqlenib';
            isApprovedStatus = false;
          }
        } else if (scenarioBucket == 17 && r == 0) {
          isApprovedStatus = false;
          switch (rng.nextInt(3)) {
            case 0:
              status = 'Gözləmədə';
              if (rng.nextBool()) {
                excludedStatuses.add('GÖZLƏMƏDƏ');
              }
            case 1:
              status = '   ';
            default:
              status = null;
          }
        } else if (forceExcludedStatus) {
          isApprovedStatus = false;
          status = 'Cancelled';
        }

        // Amount variants: positive, zero, negative, over-ceiling.
        var amountMinor = <int>[
          500,
          12550,
          30000,
          95000,
          150050,
          280000,
        ][rng.nextInt(6)];
        if (scenarioBucket == 4 && r == 0) {
          amountMinor = -4500;
        } else if (scenarioBucket == 5 && r == 0) {
          amountMinor = 0;
        } else if (scenarioBucket == 6 && r == 0) {
          amountMinor = ceilingMinor + 5000;
        }

        // Name / alias / externalId / unresolved / oversized variants.
        String? rowName = emp.fullName;
        String? rowExternalId;
        if (emp.externalId != null && rng.nextInt(3) == 0) {
          rowExternalId = emp.externalId;
        } else if (rng.nextInt(4) == 0) {
          rowName = _decorateNameForNormalization(rng, emp.fullName);
        } else {
          final matchingAlias = aliases
              .where((a) => a.employeeId == emp.id)
              .firstOrNull;
          if (matchingAlias != null && rng.nextBool()) {
            rowName = matchingAlias.aliasName;
          }
        }

        if (scenarioBucket == 18 && r == 0) {
          rowName = 'Naməlum Əməkdaş';
          rowExternalId = null;
          final issueId = 'unresolvedEmployee:row:$rowIndex';
          final reason = const <String>[
            '',
            '   ',
            'Əllə uyğunlaşdırıldı',
          ][rng.nextInt(3)];
          resolutions[issueId] = IssueResolution(
            issueId: issueId,
            confirmed: true,
            reason: reason,
            mappedEmployeeId: rng.nextInt(4) == 0 ? null : employees.first.id,
            excludeRow: rng.nextInt(4) == 0,
          );
        } else if (scenarioBucket == 19 && r == 0 && employees.length >= 3) {
          rowExternalId = 'FS-DUP';
          final issueId = 'ambiguousEmployeeMatch:row:$rowIndex';
          switch (rng.nextInt(5)) {
            case 1:
              resolutions[issueId] = IssueResolution(
                issueId: issueId,
                confirmed: true,
                reason: 'Kod yoxlanıldı',
                mappedEmployeeId: employees[1].id,
              );
            case 2:
              resolutions[issueId] = IssueResolution(
                issueId: issueId,
                confirmed: true,
                reason: ' ',
                mappedEmployeeId: employees[1].id,
              );
            case 3:
              resolutions[issueId] = IssueResolution(
                issueId: issueId,
                confirmed: true,
                reason: 'Kənar əməkdaş',
                mappedEmployeeId: employees[2].id,
              );
            case 4:
              resolutions[issueId] = IssueResolution(
                issueId: issueId,
                confirmed: true,
                reason: 'Sətir istisna edildi',
                excludeRow: true,
              );
          }
        } else if (scenarioBucket == 8 && r == 0) {
          rowName = 'Naməlum Əməkdaş';
          rowExternalId = null;
          final issueId = 'unresolvedEmployee:row:$rowIndex';
          final action = rng.nextInt(3);
          if (action == 1) {
            resolutions[issueId] = IssueResolution(
              issueId: issueId,
              confirmed: true,
              reason: 'Mapped manually',
              mappedEmployeeId: employees.first.id,
            );
          } else if (action == 2) {
            resolutions[issueId] = IssueResolution(
              issueId: issueId,
              confirmed: true,
              reason: 'Excluded test row',
              excludeRow: true,
            );
          }
        } else if (scenarioBucket == 11 && r == 0) {
          final mode = rng.nextInt(2);
          if (mode == 0) {
            rowName = '   ';
            rowExternalId = null;
          } else {
            rowName = List<String>.filled(105, 'A').join();
            rowExternalId = null;
          }
        }

        // Repeated saleId blocking case on bucket 9.
        String? saleId = 'S_${i}_$r';
        if (scenarioBucket == 9 && r > 0) {
          saleId = ' S_${i}_0 ';
        } else if (scenarioBucket == 7 && r > 0) {
          // Possible duplicate row (same employee, date, status, amount,
          // distinct saleId).
          final firstApproved = rows
              .where(
                (prev) =>
                    prev.kind == RowKind.data &&
                    prev.date == runDate &&
                    prev.amount != null,
              )
              .firstOrNull;
          if (firstApproved != null) {
            rowName = firstApproved.employeeName;
            rowExternalId = firstApproved.employeeExternalId;
            amountMinor = firstApproved.amount!.minorUnits;
          }
        }

        rows.add(
          RawSaleRow(
            rowIndex: rowIndex,
            location: location,
            kind: RowKind.data,
            date: rowDate,
            employeeName: rowName,
            employeeExternalId: rowExternalId,
            saleId: saleId,
            status: status,
            amount: Money.fromMinorUnits(amountMinor),
          ),
        );

        // Track potential resolutions for confirmable flags.
        if (!emp.isActive) {
          _maybeResolve(
            rng,
            resolutions,
            'inactiveEmployeeWithSales:row:$rowIndex',
            allowExclude: true,
          );
        }
        if (amountMinor < 0) {
          _maybeResolve(
            rng,
            resolutions,
            'negativeAmount:row:$rowIndex',
            allowExclude: true,
          );
        } else if (amountMinor == 0 && flagZeroAmounts) {
          _maybeResolve(
            rng,
            resolutions,
            'zeroAmount:row:$rowIndex',
            allowExclude: true,
          );
        }
        if (amountMinor > ceilingMinor) {
          _maybeResolve(
            rng,
            resolutions,
            'overRowCeiling:row:$rowIndex',
            allowExclude: true,
          );
        }
        if (scenarioBucket == 7) {
          _maybeResolve(
            rng,
            resolutions,
            'possibleDuplicateRow:row:$rowIndex',
            allowExclude: true,
          );
        }

        if (rowDate == runDate && (missingStatusColumn || isApprovedStatus)) {
          runningExpectedTotal += amountMinor;
        }
      }

      // Bucket 21: repeat an existing row index.
      if (scenarioBucket == 21 && rows.isNotEmpty) {
        final source = rows[rng.nextInt(rows.length)];
        rows.add(
          RawSaleRow(
            rowIndex: source.rowIndex,
            location: source.location,
            kind: RowKind.data,
            date: runDate,
            employeeName: employees.first.fullName,
            status: 'Approved',
            amount: Money.fromMinorUnits(1000),
          ),
        );
      }

      // Bucket 22: a large negative row for the first employee.
      if (scenarioBucket == 22) {
        final rowIndex = currentRowIndex++;
        rows.add(
          RawSaleRow(
            rowIndex: rowIndex,
            location: CellLocation(
              sheet: 'Satış',
              row: rowIndex,
              column: 'Amount',
            ),
            kind: RowKind.data,
            date: runDate,
            employeeName: employees.first.fullName,
            status: 'Approved',
            amount: Money.fromMinorUnits(-500000),
          ),
        );
        runningExpectedTotal -= 500000;
        _maybeResolve(
          rng,
          resolutions,
          'negativeAmount:row:$rowIndex',
          allowExclude: true,
        );
      }

      // Bucket 23: total row over all detail rows (match), over approved
      // rows only, or off by one.
      if (scenarioBucket == 23) {
        var allDetail = 0;
        for (final row in rows) {
          if (row.kind == RowKind.data && row.amount != null) {
            allDetail += row.amount!.minorUnits;
          }
        }
        final totalRowIndex = currentRowIndex++;
        final pick = rng.nextInt(3);
        rows.add(
          RawSaleRow(
            rowIndex: totalRowIndex,
            location: CellLocation(
              sheet: 'Satış',
              row: totalRowIndex,
              column: 'Amount',
            ),
            kind: RowKind.totalOrSubtotal,
            amount: Money.fromMinorUnits(
              pick == 0
                  ? allDetail
                  : (pick == 1 ? runningExpectedTotal : allDetail + 1),
            ),
          ),
        );
      }

      // Add total row matching or mismatching on bucket 2 and bucket 3.
      if (scenarioBucket == 2 || scenarioBucket == 3) {
        final totalRowIndex = currentRowIndex++;
        final delta = scenarioBucket == 2 ? 0 : (rng.nextBool() ? 1 : -100);
        // Note: if any user exclusions happened, matching runningExpectedTotal
        // matches approvedInputSum! If some rows were rejected/unresolved,
        // totalRowMismatch can still intentionally trigger and test reconciliation.
        rows.add(
          RawSaleRow(
            rowIndex: totalRowIndex,
            location: CellLocation(
              sheet: 'Satış',
              row: totalRowIndex,
              column: 'Amount',
            ),
            kind: RowKind.totalOrSubtotal,
            amount: Money.fromMinorUnits(runningExpectedTotal + delta),
          ),
        );
      }
    }

    final structuralFlags = StructuralFlags(
      hiddenSheets: scenarioBucket == 12 && rng.nextBool()
          ? const <String>['Gizli']
          : const <String>[],
      hiddenRows: scenarioBucket == 12 && rng.nextBool()
          ? const <int>[4]
          : const <int>[],
      activeFilters: scenarioBucket == 12 && rng.nextBool(),
      mergedCellsInData: scenarioBucket == 12 && rng.nextBool(),
      missingStatusColumn: missingStatusColumn,
    );

    if (structuralFlags.hiddenSheets.isNotEmpty ||
        structuralFlags.hiddenRows.isNotEmpty) {
      _maybeResolve(
        rng,
        resolutions,
        'hiddenStructure:global',
        allowExclude: false,
      );
    }
    if (structuralFlags.activeFilters || structuralFlags.mergedCellsInData) {
      _maybeResolve(
        rng,
        resolutions,
        'activeFilterOrMergedCells:global',
        allowExclude: false,
      );
    }
    if (structuralFlags.missingStatusColumn) {
      _maybeResolve(
        rng,
        resolutions,
        'missingStatusColumn:global',
        allowExclude: false,
      );
    }
    if (forceExcludedStatus) {
      _maybeResolve(
        rng,
        resolutions,
        'noApprovedRows:global',
        allowExclude: false,
      );
    }

    final settings = RatingSettings(
      approvedStatuses: const <String>{'approved', 'confirmed', 'təsdiqlənib'},
      excludedStatuses: excludedStatuses,
      fileTotalScope: fileTotalScope,
      perRowCeiling: Money.fromMinorUnits(ceilingMinor),
      flagZeroAmounts: flagZeroAmounts,
      allowZeroSaleActiveEmployees: allowZeroSaleActive,
      resolutions: resolutions,
    );

    datasets.add(
      DifferentialDataset(
        datasetId: datasetId,
        roster: roster,
        settings: settings,
        dayInput: DayInput(
          selectedDate: selectEmptyDate
              ? emptyDate
              : (includeSelectedDate ? runDate : null),
          rows: rows,
          structuralFlags: structuralFlags,
        ),
      ),
    );
  }

  return datasets;
}

String _decorateNameForNormalization(Random rng, String name) {
  switch (rng.nextInt(4)) {
    case 0:
      return ' \u200B$name\u00A0 ';
    case 1:
      return name.replaceAll(' ', '   ');
    case 2:
      return name.replaceAll('İ', 'I\u0307').replaceAll('i', 'i\u0307');
    default:
      return name.replaceAll('ə', 'e\u0301'.substring(0, 1) == 'e' ? 'ə' : 'ə');
  }
}

void _maybeResolve(
  Random rng,
  Map<String, IssueResolution> resolutions,
  String issueId, {
  required bool allowExclude,
}) {
  final roll = rng.nextInt(4);
  if (roll == 0) {
    // Leave unconfirmed.
    return;
  }
  if (roll == 1 && allowExclude) {
    resolutions[issueId] = IssueResolution(
      issueId: issueId,
      confirmed: true,
      reason: 'Excluded by operator',
      excludeRow: true,
    );
    return;
  }
  resolutions[issueId] = IssueResolution(
    issueId: issueId,
    confirmed: true,
    reason: 'Confirmed by operator',
  );
}

({String executable, List<String> prefixArgs})? _findPythonCommand() {
  final candidates = <({String executable, List<String> prefixArgs})>[
    (executable: 'python', prefixArgs: const <String>[]),
    (executable: 'py', prefixArgs: const <String>['-3']),
    (executable: 'python3', prefixArgs: const <String>[]),
  ];

  for (final candidate in candidates) {
    try {
      final result = Process.runSync(
        candidate.executable,
        <String>[...candidate.prefixArgs, '--version'],
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      if (result.exitCode == 0) {
        return candidate;
      }
    } on ProcessException {
      continue;
    }
  }
  return null;
}

/// CLI entrypoint running either the 1,000-dataset Dart-vs-Python parity check
/// or `--self-test`.
void main(List<String> args) {
  var selfTest = false;
  for (final arg in args) {
    if (arg == '--self-test') {
      selfTest = true;
    } else {
      stderr.writeln('Unknown argument: $arg');
      stderr.writeln(
        'Usage: dart run tool/run_differential_check.dart [--self-test]',
      );
      exitCode = 1;
      return;
    }
  }

  if (selfTest) {
    final passed = runPerturbationSelfTest();
    if (!passed) {
      stderr.writeln(
        'Differential self-test failed: perturbation went undetected.',
      );
      exitCode = 1;
      return;
    }
    stdout.writeln(
      'Differential self-test passed: 1-minor-unit and 1-rank perturbations '
      'were detected and rejected.',
    );
    return;
  }

  final python = _findPythonCommand();
  if (python == null) {
    stderr.writeln(
      'Unable to locate a working Python 3 interpreter (tried python, py -3, python3).',
    );
    exitCode = 1;
    return;
  }

  final oracleFile = File('tool/reference_check.py');
  if (!oracleFile.existsSync()) {
    stderr.writeln('Missing Python oracle at tool/reference_check.py.');
    exitCode = 1;
    return;
  }

  final datasets = generateDifferentialDatasets();
  final coreOutcomes = <DifferentialOutcome>[
    for (final ds in datasets) evaluateCoreDataset(ds),
  ];

  final tempDir = Directory.systemTemp.createTempSync('finsoft_diff_');
  try {
    final inputPath = '${tempDir.path}${Platform.pathSeparator}datasets.json';
    File(inputPath).writeAsStringSync(
      jsonEncode(<String, Object?>{
        'datasets': <Map<String, Object?>>[
          for (final ds in datasets) ds.toJson(),
        ],
      }),
      encoding: utf8,
    );

    final proc = Process.runSync(
      python.executable,
      <String>[...python.prefixArgs, oracleFile.path, '--input', inputPath],
      environment: <String, String>{'PYTHONUTF8': '1'},
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    );

    if (proc.exitCode != 0) {
      stderr.writeln(
        'Python oracle exited with ${proc.exitCode}: ${proc.stderr}',
      );
      exitCode = 1;
      return;
    }

    final decoded = jsonDecode(proc.stdout as String) as List<Object?>;
    final pythonOutcomes = <DifferentialOutcome>[
      for (final item in decoded)
        DifferentialOutcome.fromJson(item! as Map<String, Object?>),
    ];

    final diff = compareAllOutcomes(coreOutcomes, pythonOutcomes);
    if (diff != null) {
      stderr.writeln('Differential check FAILED: $diff');
      exitCode = 1;
      return;
    }

    final exportableCount = coreOutcomes.where((o) => o.canExport).length;
    final blockedCount = coreOutcomes.length - exportableCount;
    stdout.writeln(
      '${coreOutcomes.length}/${datasets.length} datasets matched '
      '(exportable=$exportableCount, blockedOrUnconfirmed=$blockedCount).',
    );
  } finally {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  }
}
