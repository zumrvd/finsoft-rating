import 'package:finsoft_rating/application/history/correction_target.dart';
import 'package:finsoft_rating/application/history/history_listing.dart';
import 'package:finsoft_rating/application/ports/run_repository.dart';
import 'package:finsoft_rating/application/use_cases/import_day.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';

StoredRun _run(String id, String date, {int version = 1}) => StoredRun(
  id: id,
  runDate: LocalDate.tryParse(date)!,
  versionNo: version,
  status: RunStatus.finalized,
  sourceSha256: 'a' * 64,
  parserProfileId: 'p',
  grandTotalMinor: 100,
  rowsRead: 1,
  rowsApproved: 1,
  createdAt: DateTime.utc(2026, 12, 1),
  finalizedAt: DateTime.utc(2026, 12, 1, version),
);

void main() {
  final v1 = _run('v1', '2026-12-02');
  final target = CorrectionTarget.of(v1);
  final d2 = LocalDate(2026, 12, 2);
  final d1 = LocalDate(2026, 12, 1);

  test('keeps the run, its date and the next version', () {
    expect(target.runId, 'v1');
    expect(target.runDate, d2);
    expect(target.nextVersion, 2);
  });

  test('a date question passes only when the target date is offered', () {
    expect(target.refuseDates([d1, d2]), isNull);
    expect(target.refuseDates([d1]), ImportFailureCode.correctionDateMismatch);
  });

  test('a preview passes only for the target date', () {
    expect(target.refuseDate(d2), isNull);
    expect(target.refuseDate(d1), ImportFailureCode.correctionDateMismatch);
    expect(target.refuseDate(null), ImportFailureCode.correctionDateMismatch);
  });

  test('a check passes only while the target is the latest final run', () {
    expect(target.refuseLatestFinal(v1), isNull);
    expect(
      target.refuseLatestFinal(_run('v2', '2026-12-02', version: 2)),
      ImportFailureCode.correctionTargetChanged,
    );
    expect(
      target.refuseLatestFinal(null),
      ImportFailureCode.correctionDateMismatch,
    );
    expect(
      target.refuseLatestFinal(_run('x', '2026-12-01')),
      ImportFailureCode.correctionDateMismatch,
    );
  });

  test('failures pass through untouched', () {
    expect(
      target.refusal(
        const ImportFailed(
          ImportFailure(code: ImportFailureCode.dateNotInFile),
        ),
      ),
      isNull,
    );
  });

  test('only the latest final version of a date can be corrected', () {
    final listing = HistoryListing.of([
      v1,
      _run('v2', '2026-12-02', version: 2),
      _run('other', '2026-12-01'),
    ]);
    bool latest(String id) =>
        listing.isLatestOfDate(listing.rows.firstWhere((r) => r.run.id == id));
    expect(latest('v1'), isFalse);
    expect(latest('v2'), isTrue);
    expect(latest('other'), isTrue);
  });
}
