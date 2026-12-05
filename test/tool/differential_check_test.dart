import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';

import '../../tool/run_differential_check.dart';

void main() {
  group('generateDifferentialDatasets', () {
    test(
      'generates 1000 deterministic datasets covering exportable and blocked scenarios',
      () {
        final firstRun = generateDifferentialDatasets(count: 1000, seed: 42);
        final secondRun = generateDifferentialDatasets(count: 1000, seed: 42);

        expect(firstRun, hasLength(1000));
        expect(firstRun.first.datasetId, 'ds_0001');
        expect(firstRun.last.datasetId, 'ds_1000');
        expect(firstRun.first.toJson(), secondRun.first.toJson());
        expect(firstRun.last.toJson(), secondRun.last.toJson());

        final outcomes = <DifferentialOutcome>[
          for (final ds in firstRun) evaluateCoreDataset(ds),
        ];

        final exportableCount = outcomes.where((o) => o.canExport).length;
        final blockedCount = outcomes
            .where((o) => o.blockingIssueCodes.isNotEmpty)
            .length;
        final withRankedRows = outcomes
            .where((o) => o.rankedRows.isNotEmpty)
            .length;
        final withStatusExclusions = outcomes
            .where((o) => o.statusExclusionCounts.isNotEmpty)
            .length;

        expect(exportableCount, greaterThan(100));
        expect(blockedCount, greaterThan(100));
        expect(withRankedRows, greaterThan(500));
        expect(withStatusExclusions, greaterThan(100));
      },
    );
  });

  group('compareDatasetOutcome & perturbation detection', () {
    test('returns null on exact match and JSON round-trip', () {
      final datasets = generateDifferentialDatasets(count: 20);
      final expected = <DifferentialOutcome>[
        for (final ds in datasets) evaluateCoreDataset(ds),
      ];

      final roundTripped = <DifferentialOutcome>[
        for (final outcome in expected)
          DifferentialOutcome.fromJson(<String, Object?>{
            'datasetId': outcome.datasetId,
            'canExport': outcome.canExport,
            'grandTotalMinor': outcome.grandTotalMinor,
            'rowAccounting': <String, Object?>{
              'rowsRead': outcome.rowAccounting.rowsRead,
              'approvedCount': outcome.rowAccounting.approvedCount,
              'excludedStatusCount': outcome.rowAccounting.excludedStatusCount,
              'excludedDateCount': outcome.rowAccounting.excludedDateCount,
              'blankCount': outcome.rowAccounting.blankCount,
              'rejectedCount': outcome.rowAccounting.rejectedCount,
              'userExcludedCount': outcome.rowAccounting.userExcludedCount,
              'totalRowCount': outcome.rowAccounting.totalRowCount,
            },
            'statusExclusionCounts': outcome.statusExclusionCounts,
            'blockingIssueCodes': outcome.blockingIssueCodes,
            'rankedRows': <Map<String, Object?>>[
              for (final row in outcome.rankedRows)
                <String, Object?>{
                  'rank': row.rank,
                  'employeeId': row.employeeId,
                  'displayName': row.displayName,
                  'totalMinor': row.totalMinor,
                  'approvedRowCount': row.approvedRowCount,
                  'isActive': row.isActive,
                },
            ],
          }),
      ];

      expect(compareAllOutcomes(expected, roundTripped), isNull);
    });

    test('detects 1-minor-unit and 1-rank perturbations via self-test', () {
      expect(runPerturbationSelfTest(), isTrue);
    });

    test('reports exact field mismatches on every compared property', () {
      final datasets = generateDifferentialDatasets(count: 5);
      final target = datasets
          .map(evaluateCoreDataset)
          .firstWhere((o) => o.rankedRows.isNotEmpty);

      final minorDiff = compareDatasetOutcome(
        target,
        perturbOutcomeMinorUnit(target),
      );
      expect(minorDiff, contains('grandTotalMinor mismatch'));

      final rankDiff = compareDatasetOutcome(
        target,
        perturbOutcomeRank(target),
      );
      expect(rankDiff, contains('rankedRows[0] mismatch'));

      final exportDiff = compareDatasetOutcome(
        target,
        target.copyWith(canExport: !target.canExport),
      );
      expect(exportDiff, contains('canExport mismatch'));

      final accountingDiff = compareDatasetOutcome(
        target,
        target.copyWith(
          rowAccounting: RowAccounting(
            rowsRead: target.rowAccounting.rowsRead + 1,
            approvedCount: target.rowAccounting.approvedCount,
            excludedStatusCount: target.rowAccounting.excludedStatusCount,
            excludedDateCount: target.rowAccounting.excludedDateCount,
            blankCount: target.rowAccounting.blankCount,
            rejectedCount: target.rowAccounting.rejectedCount,
            userExcludedCount: target.rowAccounting.userExcludedCount,
            totalRowCount: target.rowAccounting.totalRowCount,
          ),
        ),
      );
      expect(accountingDiff, contains('rowAccounting mismatch'));

      final statusDiff = compareDatasetOutcome(
        target,
        target.copyWith(
          statusExclusionCounts: const <String, int>{'cancelled': 99},
        ),
      );
      expect(statusDiff, contains('statusExclusionCounts mismatch'));

      final codeDiff = compareDatasetOutcome(
        target,
        target.copyWith(blockingIssueCodes: const <String>['repeatedSaleId']),
      );
      expect(codeDiff, contains('blockingIssueCodes mismatch'));
    });
  });
}
