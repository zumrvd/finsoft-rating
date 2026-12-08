import 'package:drift/drift.dart';

/// Single-row metadata table tracking the active database schema version.
@DataClassName('AppMetaRow')
class AppMeta extends Table {
  @override
  String get tableName => 'app_meta';

  @override
  bool get isStrict => true;

  /// Enforced single-row primary key (`id = 1`).
  IntColumn get id => integer().check(const CustomExpression<bool>('id = 1'))();

  /// Active database schema version (`>= 1`).
  IntColumn get schemaVersion => integer()
      .named('schema_version')
      .check(const CustomExpression<bool>('schema_version >= 1'))();

  /// Application version string that created or last migrated the schema.
  TextColumn get appVersion => text().named('app_version')();

  /// UTC ISO-8601 timestamp when metadata was initialized.
  TextColumn get createdAt => text().named('created_at')();

  /// Sequence number of the latest `audit_log` entry (`0` when empty),
  /// written in the same transaction as every append (tail anchor).
  IntColumn get auditTailSeq => integer()
      .named('audit_tail_seq')
      .withDefault(const Constant(0))
      .check(const CustomExpression<bool>('audit_tail_seq >= 0'))();

  /// `entry_hash` of the latest `audit_log` entry (genesis hash when empty).
  TextColumn get auditTailHash =>
      text().named('audit_tail_hash').withDefault(Constant('0' * 64))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Employee roster table (soft-deactivated via `is_active = 0`, never hard-deleted).
@DataClassName('EmployeeRow')
class Employees extends Table {
  @override
  String get tableName => 'employees';

  @override
  bool get isStrict => true;

  /// UUID primary key.
  TextColumn get id => text()();

  /// Canonical display name in roster spelling.
  TextColumn get fullName => text().named('full_name')();

  /// Normalized matching key (`buildNameKey`).
  TextColumn get nameKey => text().named('name_key')();

  /// Optional FinSoft external employee identifier.
  TextColumn get externalId => text().named('external_id').nullable()();

  /// Active flag (`1` active, `0` inactive).
  IntColumn get isActive => integer()
      .named('is_active')
      .check(const CustomExpression<bool>('is_active IN (0, 1)'))();

  /// UTC ISO-8601 creation timestamp.
  TextColumn get createdAt => text().named('created_at')();

  /// UTC ISO-8601 last-update timestamp.
  TextColumn get updatedAt => text().named('updated_at')();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Immutable versioned Excel parser profiles.
@DataClassName('ParserProfileRow')
class ParserProfiles extends Table {
  @override
  String get tableName => 'parser_profiles';

  @override
  bool get isStrict => true;

  /// UUID primary key.
  TextColumn get id => text()();

  /// Monotonic profile version (`>= 1`).
  IntColumn get versionNo => integer()
      .named('version_no')
      .check(const CustomExpression<bool>('version_no >= 1'))();

  /// Profile identifier/name.
  TextColumn get name => text()();

  /// Serialized JSON column-mapping and format configuration.
  TextColumn get configJson => text().named('config_json')();

  /// Active flag (`1` active, `0` inactive).
  IntColumn get isActive => integer()
      .named('is_active')
      .check(const CustomExpression<bool>('is_active IN (0, 1)'))();

  /// UTC ISO-8601 creation timestamp.
  TextColumn get createdAt => text().named('created_at')();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Daily rating runs (immutable once `status = 'final'`).
@DataClassName('RunRecord')
class Runs extends Table {
  @override
  String get tableName => 'runs';

  @override
  bool get isStrict => true;

  /// UUID primary key.
  TextColumn get id => text()();

  /// Strict `YYYY-MM-DD` run date.
  TextColumn get runDate => text().named('run_date')();

  /// Daily version number (`>= 1`), unique per `run_date` among
  /// non-quarantined runs.
  IntColumn get versionNo => integer()
      .named('version_no')
      .check(const CustomExpression<bool>('version_no >= 1'))();

  /// Lifecycle status: `draft`, `final`, or `quarantined`.
  TextColumn get status => text().check(
    const CustomExpression<bool>("status IN ('draft', 'final', 'quarantined')"),
  )();

  /// SHA-256 hex digest of the copied source `.xlsx`.
  TextColumn get sourceSha256 => text().named('source_sha256')();

  /// SHA-256 hex digest of the exported `.xlsx` (populated on finalization).
  TextColumn get outputSha256 => text().named('output_sha256').nullable()();

  /// Exported `.xlsx` file path.
  TextColumn get outputPath => text().named('output_path').nullable()();

  /// Read-only archive path for the source `.xlsx`.
  TextColumn get archiveSourcePath =>
      text().named('archive_source_path').nullable()();

  /// Read-only archive path for the exported `.xlsx`.
  TextColumn get archiveOutputPath =>
      text().named('archive_output_path').nullable()();

  /// Parser profile version used for this run.
  TextColumn get parserProfileId =>
      text().named('parser_profile_id').references(ParserProfiles, #id)();

  /// Grand total in integer minor units (cents).
  IntColumn get grandTotalMinor => integer()
      .named('grand_total_minor')
      .check(
        const CustomExpression<bool>(
          'grand_total_minor BETWEEN -1000000000000000000 AND 1000000000000000000',
        ),
      )();

  /// Total data rows read from source (`>= 0`).
  IntColumn get rowsRead => integer()
      .named('rows_read')
      .check(const CustomExpression<bool>('rows_read >= 0'))();

  /// Total approved rows included in ranking (`>= 0`).
  IntColumn get rowsApproved => integer()
      .named('rows_approved')
      .check(const CustomExpression<bool>('rows_approved >= 0'))();

  /// Optional reason when this run is a corrected version.
  TextColumn get correctionReason =>
      text().named('correction_reason').nullable()();

  /// Optional ID of the prior run superseded by this corrected version.
  TextColumn get supersedesRunId =>
      text().named('supersedes_run_id').nullable().references(Runs, #id)();

  /// UTC ISO-8601 creation timestamp.
  TextColumn get createdAt => text().named('created_at')();

  /// UTC ISO-8601 finalization timestamp.
  TextColumn get finalizedAt => text().named('finalized_at').nullable()();

  /// Review summary, set at finalization (S29, Tarixçə): orange rows.
  IntColumn get warnCount => integer()
      .named('warn_count')
      .nullable()
      .check(const CustomExpression<bool>('warn_count >= 0'))();

  /// Review summary: red rows corrected back to the computed total.
  IntColumn get fixedRedCount => integer()
      .named('fixed_red_count')
      .nullable()
      .check(const CustomExpression<bool>('fixed_red_count >= 0'))();

  /// Review summary: red rows approved through dialog A (A-023).
  IntColumn get allowedRedCount => integer()
      .named('allowed_red_count')
      .nullable()
      .check(const CustomExpression<bool>('allowed_red_count >= 0'))();

  /// Review summary: issue decisions taken (confirmed or excluded).
  IntColumn get decisionCount => integer()
      .named('decision_count')
      .nullable()
      .check(const CustomExpression<bool>('decision_count >= 0'))();

  /// Review summary: total the final file shows (minor units; differs
  /// from [grandTotalMinor] only by allowed red rows).
  IntColumn get shownTotalMinor => integer()
      .named('shown_total_minor')
      .nullable()
      .check(
        const CustomExpression<bool>(
          'shown_total_minor BETWEEN 0 AND 1000000000000000000',
        ),
      )();

  @override
  Set<Column<Object>> get primaryKey => {id};

  // `(run_date, version_no)` is unique among non-quarantined runs through
  // the partial index `idx_runs_date_version_live` (see `DbTriggers`), so a
  // crash-quarantined run keeps its evidence but frees its version number.
}

/// Ranked employee rows belonging to a run (immutable once the parent run is `final`).
@DataClassName('RunRowRecord')
class RunRows extends Table {
  @override
  String get tableName => 'run_rows';

  @override
  bool get isStrict => true;

  /// UUID primary key.
  TextColumn get id => text()();

  /// Parent run ID.
  TextColumn get runId => text().named('run_id').references(Runs, #id)();

  /// Employee ID.
  TextColumn get employeeId =>
      text().named('employee_id').references(Employees, #id)();

  /// Employee display name snapshot at run time.
  TextColumn get employeeNameSnapshot =>
      text().named('employee_name_snapshot')();

  /// Competition rank (`>= 1`).
  IntColumn get rank =>
      integer().check(const CustomExpression<bool>('rank >= 1'))();

  /// Employee total in integer minor units (cents).
  IntColumn get totalMinor => integer()
      .named('total_minor')
      .check(
        const CustomExpression<bool>(
          'total_minor BETWEEN -1000000000000000000 AND 1000000000000000000',
        ),
      )();

  /// Number of approved sales rows aggregated (`>= 0`).
  IntColumn get approvedRowCount => integer()
      .named('approved_row_count')
      .check(const CustomExpression<bool>('approved_row_count >= 0'))();

  /// Employee active status snapshot at run time (`1` active, `0` inactive).
  IntColumn get isActiveSnapshot => integer()
      .named('is_active_snapshot')
      .check(const CustomExpression<bool>('is_active_snapshot IN (0, 1)'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Validation issues and operator confirmations recorded for a run.
@DataClassName('RunIssueRecord')
class RunIssues extends Table {
  @override
  String get tableName => 'run_issues';

  @override
  bool get isStrict => true;

  /// UUID primary key.
  TextColumn get id => text()();

  /// Parent run ID.
  TextColumn get runId => text().named('run_id').references(Runs, #id)();

  /// Machine-readable issue code.
  TextColumn get issueCode => text().named('issue_code')();

  /// Severity: `blocking`, `needs_confirmation`, or `info`.
  TextColumn get severity => text().check(
    const CustomExpression<bool>(
      "severity IN ('blocking', 'needs_confirmation', 'info')",
    ),
  )();

  /// Optional JSON cell coordinates (`sheet`, `row`, `column`).
  TextColumn get locationJson => text().named('location_json').nullable()();

  /// JSON-encoded structured parameters (no prose).
  TextColumn get paramsJson => text().named('params_json')();

  /// Confirmation flag (`0` unconfirmed, `1` confirmed).
  IntColumn get confirmed =>
      integer().check(const CustomExpression<bool>('confirmed IN (0, 1)'))();

  /// Operator resolution reason (non-empty when confirmed).
  TextColumn get resolutionReason =>
      text().named('resolution_reason').nullable()();

  /// Actor ID who resolved/confirmed the issue.
  TextColumn get resolvedBy => text().named('resolved_by').nullable()();

  /// UTC ISO-8601 resolution timestamp.
  TextColumn get resolvedAt => text().named('resolved_at').nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Append-only, SHA-256 hash-chained audit log (codes, counts, IDs, hashes only).
@DataClassName('AuditLogRow')
class AuditLog extends Table {
  @override
  String get tableName => 'audit_log';

  @override
  bool get isStrict => true;

  /// Strictly monotonic sequence number.
  IntColumn get seq => integer().autoIncrement()();

  /// Unique UUID event identifier.
  TextColumn get id => text().unique()();

  /// UTC ISO-8601 event timestamp.
  TextColumn get occurredAt => text().named('occurred_at')();

  /// Actor identifier.
  TextColumn get actorId => text().named('actor_id')();

  /// Actor role.
  TextColumn get actorRole => text().named('actor_role')();

  /// Machine-readable action code.
  TextColumn get actionCode => text().named('action_code')();

  /// Target entity type (`run`, `employee`, `settings`, etc.).
  TextColumn get entityType => text().named('entity_type')();

  /// Target entity ID.
  TextColumn get entityId => text().named('entity_id')();

  /// JSON-encoded codes/counts/IDs metadata (never names, amounts, or raw rows).
  TextColumn get metadataJson => text().named('metadata_json')();

  /// SHA-256 hex digest of the previous entry (`'0' * 64` for genesis).
  TextColumn get prevHash => text().named('prev_hash')();

  /// SHA-256 hex digest of `prev_hash|canonical_entry`.
  TextColumn get entryHash => text().named('entry_hash')();
}

/// Application settings key-value store.
@DataClassName('SettingRow')
class Settings extends Table {
  @override
  String get tableName => 'settings';

  @override
  bool get isStrict => true;

  /// Setting key.
  TextColumn get key => text()();

  /// JSON-encoded setting value.
  TextColumn get valueJson => text().named('value_json')();

  /// UTC ISO-8601 last-update timestamp.
  TextColumn get updatedAt => text().named('updated_at')();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
