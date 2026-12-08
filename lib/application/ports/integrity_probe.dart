/// What the audit chain check found.
final class AuditChainStatus {
  /// Creates an [AuditChainStatus].
  const AuditChainStatus({
    required this.isValid,
    required this.totalEntries,
    this.brokenAtSeq,
    this.tailAnchorMatched = true,
    this.errorCode,
  });

  /// Every link and hash is right and the tail anchor matches.
  final bool isValid;

  /// Entries read.
  final int totalEntries;

  /// First entry whose link or hash is wrong, if any.
  final int? brokenAtSeq;

  /// Whether the last entry matches the stored tail anchor (a deleted tail
  /// is caught here).
  final bool tailAnchorMatched;

  /// Set when the log could not be read at all.
  final String? errorCode;
}

/// The database-side checks of "Bütövlüyü yoxla": SQLite's own integrity
/// check, the immutability triggers and the audit hash chain. Each check
/// answers on its own; none throws.
abstract interface class IntegrityProbe {
  /// `null` when `PRAGMA integrity_check` returns `ok`, else a detail code.
  Future<String?> checkDatabase();

  /// `null` when every required trigger and index is installed as
  /// expected, else a detail code.
  Future<String?> checkTriggers();

  /// Recomputes every link of the audit hash chain.
  Future<AuditChainStatus> checkAuditChain();
}
