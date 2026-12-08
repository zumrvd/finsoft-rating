import '../ports/run_repository.dart';

/// The Status column of Tarixçə (DESIGN §11), most serious first.
enum HistoryStatus {
  /// Red rows were approved through dialog A ("İcazəli qırmızı ilə").
  allowedRed,

  /// A corrected version, v2 or later ("Düzəliş (v{n})").
  correction,

  /// Approved with orange rows, corrected red rows or issue decisions
  /// ("Qeydlərlə təsdiqlənib").
  withNotes,

  /// Approved with nothing to note ("Təsdiqlənib").
  approved,
}

/// One Tarixçə row: a final run with what its review found.
final class HistoryRow {
  /// Creates a [HistoryRow].
  const HistoryRow({
    required this.run,
    required this.status,
    required this.fileName,
    required this.shownTotalMinor,
  });

  /// The final run.
  final StoredRun run;

  /// Its status.
  final HistoryStatus status;

  /// File name of the exported result (no folder).
  final String fileName;

  /// Total the final file shows (the grand total when unknown).
  final int shownTotalMinor;

  /// The review summary, `null` for a run finalized before S29.
  RunReviewSummary? get review => run.review;

  /// ⚠ + ✕ fixed + ✕ allowed (0 when unknown).
  int get differenceCount {
    final r = run.review;
    return r == null ? 0 : r.warnCount + r.fixedRedCount + r.allowedRedCount;
  }
}

/// The filters of the Tarixçə screen, all live.
final class HistoryFilter {
  /// Creates a [HistoryFilter]; the default shows every row.
  const HistoryFilter({
    this.date = '',
    this.status,
    this.onlyDifferences = false,
    this.onlyAllowedRed = false,
  });

  /// Contains-match on the ISO date (`2026-11`).
  final String date;

  /// Only this status, or every status when `null` ("Hamısı").
  final HistoryStatus? status;

  /// "Yalnız fərqi olanlar (⚠ / ✕)".
  final bool onlyDifferences;

  /// "Yalnız icazəli qırmızı".
  final bool onlyAllowedRed;
}

/// Final runs as Tarixçə lists them: the most recently finalized first
/// (so a run finished today is on top), then newer date, then higher
/// version. Draft and quarantined runs are not listed. Pure: no IO.
final class HistoryListing {
  HistoryListing._(this.rows);

  /// Builds the listing from every stored run.
  factory HistoryListing.of(List<StoredRun> runs) {
    final finals = runs.where((r) => r.status == RunStatus.finalized).toList()
      ..sort(_newestFirst);
    return HistoryListing._(List.unmodifiable(finals.map(_row)));
  }

  /// Every final run, newest first.
  final List<HistoryRow> rows;

  /// Whether [row] is the latest final version of its date, the only one
  /// a corrected version can start from.
  bool isLatestOfDate(HistoryRow row) => !rows.any(
    (r) =>
        r.run.runDate == row.run.runDate && r.run.versionNo > row.run.versionNo,
  );

  /// The rows that pass [filter], in the same order.
  List<HistoryRow> filter(HistoryFilter filter) {
    final date = filter.date.trim();
    return [
      for (final row in rows)
        if ((date.isEmpty || row.run.runDate.toIsoString().contains(date)) &&
            (filter.status == null || row.status == filter.status) &&
            (!filter.onlyDifferences || row.differenceCount > 0) &&
            (!filter.onlyAllowedRed || (row.review?.allowedRedCount ?? 0) > 0))
          row,
    ];
  }

  static int _newestFirst(StoredRun a, StoredRun b) {
    final at = a.finalizedAt;
    final bt = b.finalizedAt;
    if (at != null && bt != null && at != bt) return bt.compareTo(at);
    if (at != bt) return at == null ? 1 : -1;
    final byDate = b.runDate.compareTo(a.runDate);
    if (byDate != 0) return byDate;
    return b.versionNo.compareTo(a.versionNo);
  }

  static HistoryRow _row(StoredRun run) {
    final review = run.review;
    return HistoryRow(
      run: run,
      status: statusOf(run),
      fileName: _baseName(run.outputPath ?? ''),
      shownTotalMinor: review?.shownTotalMinor ?? run.grandTotalMinor,
    );
  }

  /// The status of a final run: allowed red rows, else a corrected
  /// version, else anything to note, else plain approved.
  static HistoryStatus statusOf(StoredRun run) {
    final r = run.review;
    if (r != null && r.allowedRedCount > 0) return HistoryStatus.allowedRed;
    if (run.versionNo > 1) return HistoryStatus.correction;
    if (r != null && r.warnCount + r.fixedRedCount + r.decisionCount > 0) {
      return HistoryStatus.withNotes;
    }
    return HistoryStatus.approved;
  }

  /// The last part of a Windows or POSIX path.
  static String _baseName(String path) {
    final cut = path.lastIndexOf(RegExp(r'[\\/]'));
    return cut < 0 ? path : path.substring(cut + 1);
  }
}
