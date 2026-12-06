import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../db/app_database.dart';
import '../db/db_failure.dart';

/// Result of verifying the SHA-256 hash chain across `audit_log`.
final class AuditChainVerificationResult {
  /// Creates an [AuditChainVerificationResult].
  const AuditChainVerificationResult({
    required this.isValid,
    required this.totalEntries,
    this.brokenAtSeq,
    this.tailAnchorMatched = true,
  });

  /// Whether the last entry matches the tail anchor stored in `app_meta`.
  final bool tailAnchorMatched;

  /// Whether every entry from genesis to the tail has valid links and hashes.
  final bool isValid;

  /// Total number of `audit_log` rows inspected.
  final int totalEntries;

  /// Sequence number of the first invalid entry, or `null` when [isValid] is true.
  final int? brokenAtSeq;
}

/// Append-only, SHA-256 hash-chained audit logger backed by `audit_log`.
final class AuditLogService {
  /// Creates an [AuditLogService] bound to [db].
  AuditLogService(
    this._db, {
    DateTime Function()? nowUtc,
    String Function()? nextId,
  }) : _nowUtc = nowUtc ?? _defaultNowUtc,
       _nextId = nextId ?? _defaultNextId;

  /// 64-zero SHA-256 genesis `prev_hash` for the first `audit_log` entry.
  static final String genesisPrevHash = '0' * 64;

  static const Uuid _uuid = Uuid();

  final AppDatabase _db;
  final DateTime Function() _nowUtc;
  final String Function() _nextId;

  static DateTime _defaultNowUtc() => DateTime.now().toUtc();
  static String _defaultNextId() => _uuid.v4();

  /// Appends a new hash-chained audit entry inside a single transaction.
  ///
  /// Callers must pass only codes, counts, and entity IDs in [metadata]—never
  /// employee names, monetary amounts, or full sales rows.
  Future<AuditLogRow> append({
    required String actorId,
    required String actorRole,
    required String actionCode,
    required String entityType,
    required String entityId,
    Map<String, Object?> metadata = const <String, Object?>{},
  }) {
    return _db.transaction(() async {
      final latestRows =
          await (_db.select(_db.auditLog)
                ..orderBy([(t) => OrderingTerm.desc(t.seq)])
                ..limit(1))
              .get();
      final prevHash = latestRows.isEmpty
          ? genesisPrevHash
          : latestRows.first.entryHash;

      final id = _nextId();
      final occurredAt = _nowUtc().toUtc().toIso8601String();
      final metadataJson = jsonEncode(metadata);
      final entryHash = computeEntryHash(
        prevHash: prevHash,
        id: id,
        occurredAt: occurredAt,
        actorId: actorId,
        actorRole: actorRole,
        actionCode: actionCode,
        entityType: entityType,
        entityId: entityId,
        metadataJson: metadataJson,
      );

      final inserted = await _db
          .into(_db.auditLog)
          .insertReturning(
            AuditLogCompanion.insert(
              id: id,
              occurredAt: occurredAt,
              actorId: actorId,
              actorRole: actorRole,
              actionCode: actionCode,
              entityType: entityType,
              entityId: entityId,
              metadataJson: metadataJson,
              prevHash: prevHash,
              entryHash: entryHash,
            ),
          );

      // Tail anchor (same transaction): truncating the log's tail can no
      // longer pass verification unnoticed.
      final updatedMeta =
          await (_db.update(_db.appMeta)..where((t) => t.id.equals(1))).write(
            AppMetaCompanion(
              auditTailSeq: Value(inserted.seq),
              auditTailHash: Value(inserted.entryHash),
            ),
          );
      if (updatedMeta != 1) {
        throw const DbFailure(
          code: DbFailureCode.corruptDatabase,
          operation: 'audit_tail_anchor',
          detailCode: 'app_meta_missing',
        );
      }
      return inserted;
    });
  }

  /// Scans `audit_log` in `seq ASC` order, recomputes every SHA-256 link, and
  /// checks the last entry against the tail anchor in `app_meta`.
  Future<AuditChainVerificationResult> verifyChain() async {
    final rows = await (_db.select(
      _db.auditLog,
    )..orderBy([(t) => OrderingTerm.asc(t.seq)])).get();

    var expectedPrevHash = genesisPrevHash;
    for (final row in rows) {
      if (row.prevHash != expectedPrevHash) {
        return AuditChainVerificationResult(
          isValid: false,
          totalEntries: rows.length,
          brokenAtSeq: row.seq,
        );
      }

      final recomputedHash = computeEntryHash(
        prevHash: row.prevHash,
        id: row.id,
        occurredAt: row.occurredAt,
        actorId: row.actorId,
        actorRole: row.actorRole,
        actionCode: row.actionCode,
        entityType: row.entityType,
        entityId: row.entityId,
        metadataJson: row.metadataJson,
      );

      if (row.entryHash != recomputedHash) {
        return AuditChainVerificationResult(
          isValid: false,
          totalEntries: rows.length,
          brokenAtSeq: row.seq,
        );
      }

      expectedPrevHash = row.entryHash;
    }

    final meta = await _db.select(_db.appMeta).getSingleOrNull();
    final tailSeq = rows.isEmpty ? 0 : rows.last.seq;
    final tailHash = rows.isEmpty ? genesisPrevHash : rows.last.entryHash;
    final tailAnchorMatched =
        meta != null &&
        meta.auditTailSeq == tailSeq &&
        meta.auditTailHash == tailHash;

    return AuditChainVerificationResult(
      isValid: tailAnchorMatched,
      totalEntries: rows.length,
      tailAnchorMatched: tailAnchorMatched,
    );
  }

  /// Computes `SHA-256(prev_hash + '|' + canonical_json)` in lowercase hex.
  static String computeEntryHash({
    required String prevHash,
    required String id,
    required String occurredAt,
    required String actorId,
    required String actorRole,
    required String actionCode,
    required String entityType,
    required String entityId,
    required String metadataJson,
  }) {
    final canonicalJson = jsonEncode(<String, String>{
      'id': id,
      'occurred_at': occurredAt,
      'actor_id': actorId,
      'actor_role': actorRole,
      'action_code': actionCode,
      'entity_type': entityType,
      'entity_id': entityId,
      'metadata_json': metadataJson,
    });
    final payload = '$prevHash|$canonicalJson';
    return sha256.convert(utf8.encode(payload)).toString();
  }
}
