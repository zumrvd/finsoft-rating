// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $AppMetaTable extends AppMeta with TableInfo<$AppMetaTable, AppMetaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppMetaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>('id = 1'),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _schemaVersionMeta = const VerificationMeta(
    'schemaVersion',
  );
  @override
  late final GeneratedColumn<int> schemaVersion = GeneratedColumn<int>(
    'schema_version',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>('schema_version >= 1'),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _appVersionMeta = const VerificationMeta(
    'appVersion',
  );
  @override
  late final GeneratedColumn<String> appVersion = GeneratedColumn<String>(
    'app_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _auditTailSeqMeta = const VerificationMeta(
    'auditTailSeq',
  );
  @override
  late final GeneratedColumn<int> auditTailSeq = GeneratedColumn<int>(
    'audit_tail_seq',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>('audit_tail_seq >= 0'),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _auditTailHashMeta = const VerificationMeta(
    'auditTailHash',
  );
  @override
  late final GeneratedColumn<String> auditTailHash = GeneratedColumn<String>(
    'audit_tail_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant('0' * 64),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    schemaVersion,
    appVersion,
    createdAt,
    auditTailSeq,
    auditTailHash,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_meta';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppMetaRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('schema_version')) {
      context.handle(
        _schemaVersionMeta,
        schemaVersion.isAcceptableOrUnknown(
          data['schema_version']!,
          _schemaVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_schemaVersionMeta);
    }
    if (data.containsKey('app_version')) {
      context.handle(
        _appVersionMeta,
        appVersion.isAcceptableOrUnknown(data['app_version']!, _appVersionMeta),
      );
    } else if (isInserting) {
      context.missing(_appVersionMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('audit_tail_seq')) {
      context.handle(
        _auditTailSeqMeta,
        auditTailSeq.isAcceptableOrUnknown(
          data['audit_tail_seq']!,
          _auditTailSeqMeta,
        ),
      );
    }
    if (data.containsKey('audit_tail_hash')) {
      context.handle(
        _auditTailHashMeta,
        auditTailHash.isAcceptableOrUnknown(
          data['audit_tail_hash']!,
          _auditTailHashMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AppMetaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppMetaRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      schemaVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}schema_version'],
      )!,
      appVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}app_version'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      auditTailSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}audit_tail_seq'],
      )!,
      auditTailHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}audit_tail_hash'],
      )!,
    );
  }

  @override
  $AppMetaTable createAlias(String alias) {
    return $AppMetaTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class AppMetaRow extends DataClass implements Insertable<AppMetaRow> {
  /// Enforced single-row primary key (`id = 1`).
  final int id;

  /// Active database schema version (`>= 1`).
  final int schemaVersion;

  /// Application version string that created or last migrated the schema.
  final String appVersion;

  /// UTC ISO-8601 timestamp when metadata was initialized.
  final String createdAt;

  /// Sequence number of the latest `audit_log` entry (`0` when empty),
  /// written in the same transaction as every append (tail anchor).
  final int auditTailSeq;

  /// `entry_hash` of the latest `audit_log` entry (genesis hash when empty).
  final String auditTailHash;
  const AppMetaRow({
    required this.id,
    required this.schemaVersion,
    required this.appVersion,
    required this.createdAt,
    required this.auditTailSeq,
    required this.auditTailHash,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['schema_version'] = Variable<int>(schemaVersion);
    map['app_version'] = Variable<String>(appVersion);
    map['created_at'] = Variable<String>(createdAt);
    map['audit_tail_seq'] = Variable<int>(auditTailSeq);
    map['audit_tail_hash'] = Variable<String>(auditTailHash);
    return map;
  }

  AppMetaCompanion toCompanion(bool nullToAbsent) {
    return AppMetaCompanion(
      id: Value(id),
      schemaVersion: Value(schemaVersion),
      appVersion: Value(appVersion),
      createdAt: Value(createdAt),
      auditTailSeq: Value(auditTailSeq),
      auditTailHash: Value(auditTailHash),
    );
  }

  factory AppMetaRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppMetaRow(
      id: serializer.fromJson<int>(json['id']),
      schemaVersion: serializer.fromJson<int>(json['schemaVersion']),
      appVersion: serializer.fromJson<String>(json['appVersion']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
      auditTailSeq: serializer.fromJson<int>(json['auditTailSeq']),
      auditTailHash: serializer.fromJson<String>(json['auditTailHash']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'schemaVersion': serializer.toJson<int>(schemaVersion),
      'appVersion': serializer.toJson<String>(appVersion),
      'createdAt': serializer.toJson<String>(createdAt),
      'auditTailSeq': serializer.toJson<int>(auditTailSeq),
      'auditTailHash': serializer.toJson<String>(auditTailHash),
    };
  }

  AppMetaRow copyWith({
    int? id,
    int? schemaVersion,
    String? appVersion,
    String? createdAt,
    int? auditTailSeq,
    String? auditTailHash,
  }) => AppMetaRow(
    id: id ?? this.id,
    schemaVersion: schemaVersion ?? this.schemaVersion,
    appVersion: appVersion ?? this.appVersion,
    createdAt: createdAt ?? this.createdAt,
    auditTailSeq: auditTailSeq ?? this.auditTailSeq,
    auditTailHash: auditTailHash ?? this.auditTailHash,
  );
  AppMetaRow copyWithCompanion(AppMetaCompanion data) {
    return AppMetaRow(
      id: data.id.present ? data.id.value : this.id,
      schemaVersion: data.schemaVersion.present
          ? data.schemaVersion.value
          : this.schemaVersion,
      appVersion: data.appVersion.present
          ? data.appVersion.value
          : this.appVersion,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      auditTailSeq: data.auditTailSeq.present
          ? data.auditTailSeq.value
          : this.auditTailSeq,
      auditTailHash: data.auditTailHash.present
          ? data.auditTailHash.value
          : this.auditTailHash,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppMetaRow(')
          ..write('id: $id, ')
          ..write('schemaVersion: $schemaVersion, ')
          ..write('appVersion: $appVersion, ')
          ..write('createdAt: $createdAt, ')
          ..write('auditTailSeq: $auditTailSeq, ')
          ..write('auditTailHash: $auditTailHash')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    schemaVersion,
    appVersion,
    createdAt,
    auditTailSeq,
    auditTailHash,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppMetaRow &&
          other.id == this.id &&
          other.schemaVersion == this.schemaVersion &&
          other.appVersion == this.appVersion &&
          other.createdAt == this.createdAt &&
          other.auditTailSeq == this.auditTailSeq &&
          other.auditTailHash == this.auditTailHash);
}

class AppMetaCompanion extends UpdateCompanion<AppMetaRow> {
  final Value<int> id;
  final Value<int> schemaVersion;
  final Value<String> appVersion;
  final Value<String> createdAt;
  final Value<int> auditTailSeq;
  final Value<String> auditTailHash;
  const AppMetaCompanion({
    this.id = const Value.absent(),
    this.schemaVersion = const Value.absent(),
    this.appVersion = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.auditTailSeq = const Value.absent(),
    this.auditTailHash = const Value.absent(),
  });
  AppMetaCompanion.insert({
    this.id = const Value.absent(),
    required int schemaVersion,
    required String appVersion,
    required String createdAt,
    this.auditTailSeq = const Value.absent(),
    this.auditTailHash = const Value.absent(),
  }) : schemaVersion = Value(schemaVersion),
       appVersion = Value(appVersion),
       createdAt = Value(createdAt);
  static Insertable<AppMetaRow> custom({
    Expression<int>? id,
    Expression<int>? schemaVersion,
    Expression<String>? appVersion,
    Expression<String>? createdAt,
    Expression<int>? auditTailSeq,
    Expression<String>? auditTailHash,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (schemaVersion != null) 'schema_version': schemaVersion,
      if (appVersion != null) 'app_version': appVersion,
      if (createdAt != null) 'created_at': createdAt,
      if (auditTailSeq != null) 'audit_tail_seq': auditTailSeq,
      if (auditTailHash != null) 'audit_tail_hash': auditTailHash,
    });
  }

  AppMetaCompanion copyWith({
    Value<int>? id,
    Value<int>? schemaVersion,
    Value<String>? appVersion,
    Value<String>? createdAt,
    Value<int>? auditTailSeq,
    Value<String>? auditTailHash,
  }) {
    return AppMetaCompanion(
      id: id ?? this.id,
      schemaVersion: schemaVersion ?? this.schemaVersion,
      appVersion: appVersion ?? this.appVersion,
      createdAt: createdAt ?? this.createdAt,
      auditTailSeq: auditTailSeq ?? this.auditTailSeq,
      auditTailHash: auditTailHash ?? this.auditTailHash,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (schemaVersion.present) {
      map['schema_version'] = Variable<int>(schemaVersion.value);
    }
    if (appVersion.present) {
      map['app_version'] = Variable<String>(appVersion.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (auditTailSeq.present) {
      map['audit_tail_seq'] = Variable<int>(auditTailSeq.value);
    }
    if (auditTailHash.present) {
      map['audit_tail_hash'] = Variable<String>(auditTailHash.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppMetaCompanion(')
          ..write('id: $id, ')
          ..write('schemaVersion: $schemaVersion, ')
          ..write('appVersion: $appVersion, ')
          ..write('createdAt: $createdAt, ')
          ..write('auditTailSeq: $auditTailSeq, ')
          ..write('auditTailHash: $auditTailHash')
          ..write(')'))
        .toString();
  }
}

class $EmployeesTable extends Employees
    with TableInfo<$EmployeesTable, EmployeeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EmployeesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fullNameMeta = const VerificationMeta(
    'fullName',
  );
  @override
  late final GeneratedColumn<String> fullName = GeneratedColumn<String>(
    'full_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameKeyMeta = const VerificationMeta(
    'nameKey',
  );
  @override
  late final GeneratedColumn<String> nameKey = GeneratedColumn<String>(
    'name_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _externalIdMeta = const VerificationMeta(
    'externalId',
  );
  @override
  late final GeneratedColumn<String> externalId = GeneratedColumn<String>(
    'external_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<int> isActive = GeneratedColumn<int>(
    'is_active',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>('is_active IN (0, 1)'),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    fullName,
    nameKey,
    externalId,
    isActive,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'employees';
  @override
  VerificationContext validateIntegrity(
    Insertable<EmployeeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('full_name')) {
      context.handle(
        _fullNameMeta,
        fullName.isAcceptableOrUnknown(data['full_name']!, _fullNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fullNameMeta);
    }
    if (data.containsKey('name_key')) {
      context.handle(
        _nameKeyMeta,
        nameKey.isAcceptableOrUnknown(data['name_key']!, _nameKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_nameKeyMeta);
    }
    if (data.containsKey('external_id')) {
      context.handle(
        _externalIdMeta,
        externalId.isAcceptableOrUnknown(data['external_id']!, _externalIdMeta),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    } else if (isInserting) {
      context.missing(_isActiveMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  EmployeeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EmployeeRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      fullName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}full_name'],
      )!,
      nameKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_key'],
      )!,
      externalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}external_id'],
      ),
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_active'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $EmployeesTable createAlias(String alias) {
    return $EmployeesTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class EmployeeRow extends DataClass implements Insertable<EmployeeRow> {
  /// UUID primary key.
  final String id;

  /// Canonical display name in roster spelling.
  final String fullName;

  /// Normalized matching key (`buildNameKey`).
  final String nameKey;

  /// Optional FinSoft external employee identifier.
  final String? externalId;

  /// Active flag (`1` active, `0` inactive).
  final int isActive;

  /// UTC ISO-8601 creation timestamp.
  final String createdAt;

  /// UTC ISO-8601 last-update timestamp.
  final String updatedAt;
  const EmployeeRow({
    required this.id,
    required this.fullName,
    required this.nameKey,
    this.externalId,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['full_name'] = Variable<String>(fullName);
    map['name_key'] = Variable<String>(nameKey);
    if (!nullToAbsent || externalId != null) {
      map['external_id'] = Variable<String>(externalId);
    }
    map['is_active'] = Variable<int>(isActive);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  EmployeesCompanion toCompanion(bool nullToAbsent) {
    return EmployeesCompanion(
      id: Value(id),
      fullName: Value(fullName),
      nameKey: Value(nameKey),
      externalId: externalId == null && nullToAbsent
          ? const Value.absent()
          : Value(externalId),
      isActive: Value(isActive),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory EmployeeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EmployeeRow(
      id: serializer.fromJson<String>(json['id']),
      fullName: serializer.fromJson<String>(json['fullName']),
      nameKey: serializer.fromJson<String>(json['nameKey']),
      externalId: serializer.fromJson<String?>(json['externalId']),
      isActive: serializer.fromJson<int>(json['isActive']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'fullName': serializer.toJson<String>(fullName),
      'nameKey': serializer.toJson<String>(nameKey),
      'externalId': serializer.toJson<String?>(externalId),
      'isActive': serializer.toJson<int>(isActive),
      'createdAt': serializer.toJson<String>(createdAt),
      'updatedAt': serializer.toJson<String>(updatedAt),
    };
  }

  EmployeeRow copyWith({
    String? id,
    String? fullName,
    String? nameKey,
    Value<String?> externalId = const Value.absent(),
    int? isActive,
    String? createdAt,
    String? updatedAt,
  }) => EmployeeRow(
    id: id ?? this.id,
    fullName: fullName ?? this.fullName,
    nameKey: nameKey ?? this.nameKey,
    externalId: externalId.present ? externalId.value : this.externalId,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  EmployeeRow copyWithCompanion(EmployeesCompanion data) {
    return EmployeeRow(
      id: data.id.present ? data.id.value : this.id,
      fullName: data.fullName.present ? data.fullName.value : this.fullName,
      nameKey: data.nameKey.present ? data.nameKey.value : this.nameKey,
      externalId: data.externalId.present
          ? data.externalId.value
          : this.externalId,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EmployeeRow(')
          ..write('id: $id, ')
          ..write('fullName: $fullName, ')
          ..write('nameKey: $nameKey, ')
          ..write('externalId: $externalId, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    fullName,
    nameKey,
    externalId,
    isActive,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EmployeeRow &&
          other.id == this.id &&
          other.fullName == this.fullName &&
          other.nameKey == this.nameKey &&
          other.externalId == this.externalId &&
          other.isActive == this.isActive &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class EmployeesCompanion extends UpdateCompanion<EmployeeRow> {
  final Value<String> id;
  final Value<String> fullName;
  final Value<String> nameKey;
  final Value<String?> externalId;
  final Value<int> isActive;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const EmployeesCompanion({
    this.id = const Value.absent(),
    this.fullName = const Value.absent(),
    this.nameKey = const Value.absent(),
    this.externalId = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EmployeesCompanion.insert({
    required String id,
    required String fullName,
    required String nameKey,
    this.externalId = const Value.absent(),
    required int isActive,
    required String createdAt,
    required String updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       fullName = Value(fullName),
       nameKey = Value(nameKey),
       isActive = Value(isActive),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<EmployeeRow> custom({
    Expression<String>? id,
    Expression<String>? fullName,
    Expression<String>? nameKey,
    Expression<String>? externalId,
    Expression<int>? isActive,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (fullName != null) 'full_name': fullName,
      if (nameKey != null) 'name_key': nameKey,
      if (externalId != null) 'external_id': externalId,
      if (isActive != null) 'is_active': isActive,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EmployeesCompanion copyWith({
    Value<String>? id,
    Value<String>? fullName,
    Value<String>? nameKey,
    Value<String?>? externalId,
    Value<int>? isActive,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return EmployeesCompanion(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      nameKey: nameKey ?? this.nameKey,
      externalId: externalId ?? this.externalId,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (fullName.present) {
      map['full_name'] = Variable<String>(fullName.value);
    }
    if (nameKey.present) {
      map['name_key'] = Variable<String>(nameKey.value);
    }
    if (externalId.present) {
      map['external_id'] = Variable<String>(externalId.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<int>(isActive.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EmployeesCompanion(')
          ..write('id: $id, ')
          ..write('fullName: $fullName, ')
          ..write('nameKey: $nameKey, ')
          ..write('externalId: $externalId, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EmployeeAliasesTable extends EmployeeAliases
    with TableInfo<$EmployeeAliasesTable, EmployeeAliasRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EmployeeAliasesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _employeeIdMeta = const VerificationMeta(
    'employeeId',
  );
  @override
  late final GeneratedColumn<String> employeeId = GeneratedColumn<String>(
    'employee_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES employees (id)',
    ),
  );
  static const VerificationMeta _aliasNameMeta = const VerificationMeta(
    'aliasName',
  );
  @override
  late final GeneratedColumn<String> aliasName = GeneratedColumn<String>(
    'alias_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _aliasKeyMeta = const VerificationMeta(
    'aliasKey',
  );
  @override
  late final GeneratedColumn<String> aliasKey = GeneratedColumn<String>(
    'alias_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    employeeId,
    aliasName,
    aliasKey,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'employee_aliases';
  @override
  VerificationContext validateIntegrity(
    Insertable<EmployeeAliasRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('employee_id')) {
      context.handle(
        _employeeIdMeta,
        employeeId.isAcceptableOrUnknown(data['employee_id']!, _employeeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_employeeIdMeta);
    }
    if (data.containsKey('alias_name')) {
      context.handle(
        _aliasNameMeta,
        aliasName.isAcceptableOrUnknown(data['alias_name']!, _aliasNameMeta),
      );
    } else if (isInserting) {
      context.missing(_aliasNameMeta);
    }
    if (data.containsKey('alias_key')) {
      context.handle(
        _aliasKeyMeta,
        aliasKey.isAcceptableOrUnknown(data['alias_key']!, _aliasKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_aliasKeyMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  EmployeeAliasRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EmployeeAliasRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      employeeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}employee_id'],
      )!,
      aliasName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}alias_name'],
      )!,
      aliasKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}alias_key'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $EmployeeAliasesTable createAlias(String alias) {
    return $EmployeeAliasesTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class EmployeeAliasRow extends DataClass
    implements Insertable<EmployeeAliasRow> {
  /// UUID primary key.
  final String id;

  /// Owning employee ID.
  final String employeeId;

  /// Original alias display text.
  final String aliasName;

  /// Unique normalized matching key (`buildNameKey`).
  final String aliasKey;

  /// UTC ISO-8601 creation timestamp.
  final String createdAt;
  const EmployeeAliasRow({
    required this.id,
    required this.employeeId,
    required this.aliasName,
    required this.aliasKey,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['employee_id'] = Variable<String>(employeeId);
    map['alias_name'] = Variable<String>(aliasName);
    map['alias_key'] = Variable<String>(aliasKey);
    map['created_at'] = Variable<String>(createdAt);
    return map;
  }

  EmployeeAliasesCompanion toCompanion(bool nullToAbsent) {
    return EmployeeAliasesCompanion(
      id: Value(id),
      employeeId: Value(employeeId),
      aliasName: Value(aliasName),
      aliasKey: Value(aliasKey),
      createdAt: Value(createdAt),
    );
  }

  factory EmployeeAliasRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EmployeeAliasRow(
      id: serializer.fromJson<String>(json['id']),
      employeeId: serializer.fromJson<String>(json['employeeId']),
      aliasName: serializer.fromJson<String>(json['aliasName']),
      aliasKey: serializer.fromJson<String>(json['aliasKey']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'employeeId': serializer.toJson<String>(employeeId),
      'aliasName': serializer.toJson<String>(aliasName),
      'aliasKey': serializer.toJson<String>(aliasKey),
      'createdAt': serializer.toJson<String>(createdAt),
    };
  }

  EmployeeAliasRow copyWith({
    String? id,
    String? employeeId,
    String? aliasName,
    String? aliasKey,
    String? createdAt,
  }) => EmployeeAliasRow(
    id: id ?? this.id,
    employeeId: employeeId ?? this.employeeId,
    aliasName: aliasName ?? this.aliasName,
    aliasKey: aliasKey ?? this.aliasKey,
    createdAt: createdAt ?? this.createdAt,
  );
  EmployeeAliasRow copyWithCompanion(EmployeeAliasesCompanion data) {
    return EmployeeAliasRow(
      id: data.id.present ? data.id.value : this.id,
      employeeId: data.employeeId.present
          ? data.employeeId.value
          : this.employeeId,
      aliasName: data.aliasName.present ? data.aliasName.value : this.aliasName,
      aliasKey: data.aliasKey.present ? data.aliasKey.value : this.aliasKey,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EmployeeAliasRow(')
          ..write('id: $id, ')
          ..write('employeeId: $employeeId, ')
          ..write('aliasName: $aliasName, ')
          ..write('aliasKey: $aliasKey, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, employeeId, aliasName, aliasKey, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EmployeeAliasRow &&
          other.id == this.id &&
          other.employeeId == this.employeeId &&
          other.aliasName == this.aliasName &&
          other.aliasKey == this.aliasKey &&
          other.createdAt == this.createdAt);
}

class EmployeeAliasesCompanion extends UpdateCompanion<EmployeeAliasRow> {
  final Value<String> id;
  final Value<String> employeeId;
  final Value<String> aliasName;
  final Value<String> aliasKey;
  final Value<String> createdAt;
  final Value<int> rowid;
  const EmployeeAliasesCompanion({
    this.id = const Value.absent(),
    this.employeeId = const Value.absent(),
    this.aliasName = const Value.absent(),
    this.aliasKey = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EmployeeAliasesCompanion.insert({
    required String id,
    required String employeeId,
    required String aliasName,
    required String aliasKey,
    required String createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       employeeId = Value(employeeId),
       aliasName = Value(aliasName),
       aliasKey = Value(aliasKey),
       createdAt = Value(createdAt);
  static Insertable<EmployeeAliasRow> custom({
    Expression<String>? id,
    Expression<String>? employeeId,
    Expression<String>? aliasName,
    Expression<String>? aliasKey,
    Expression<String>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (employeeId != null) 'employee_id': employeeId,
      if (aliasName != null) 'alias_name': aliasName,
      if (aliasKey != null) 'alias_key': aliasKey,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EmployeeAliasesCompanion copyWith({
    Value<String>? id,
    Value<String>? employeeId,
    Value<String>? aliasName,
    Value<String>? aliasKey,
    Value<String>? createdAt,
    Value<int>? rowid,
  }) {
    return EmployeeAliasesCompanion(
      id: id ?? this.id,
      employeeId: employeeId ?? this.employeeId,
      aliasName: aliasName ?? this.aliasName,
      aliasKey: aliasKey ?? this.aliasKey,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (employeeId.present) {
      map['employee_id'] = Variable<String>(employeeId.value);
    }
    if (aliasName.present) {
      map['alias_name'] = Variable<String>(aliasName.value);
    }
    if (aliasKey.present) {
      map['alias_key'] = Variable<String>(aliasKey.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EmployeeAliasesCompanion(')
          ..write('id: $id, ')
          ..write('employeeId: $employeeId, ')
          ..write('aliasName: $aliasName, ')
          ..write('aliasKey: $aliasKey, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ParserProfilesTable extends ParserProfiles
    with TableInfo<$ParserProfilesTable, ParserProfileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ParserProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionNoMeta = const VerificationMeta(
    'versionNo',
  );
  @override
  late final GeneratedColumn<int> versionNo = GeneratedColumn<int>(
    'version_no',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>('version_no >= 1'),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _configJsonMeta = const VerificationMeta(
    'configJson',
  );
  @override
  late final GeneratedColumn<String> configJson = GeneratedColumn<String>(
    'config_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<int> isActive = GeneratedColumn<int>(
    'is_active',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>('is_active IN (0, 1)'),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    versionNo,
    name,
    configJson,
    isActive,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'parser_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<ParserProfileRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('version_no')) {
      context.handle(
        _versionNoMeta,
        versionNo.isAcceptableOrUnknown(data['version_no']!, _versionNoMeta),
      );
    } else if (isInserting) {
      context.missing(_versionNoMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('config_json')) {
      context.handle(
        _configJsonMeta,
        configJson.isAcceptableOrUnknown(data['config_json']!, _configJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_configJsonMeta);
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    } else if (isInserting) {
      context.missing(_isActiveMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ParserProfileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ParserProfileRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      versionNo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version_no'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      configJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}config_json'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_active'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $ParserProfilesTable createAlias(String alias) {
    return $ParserProfilesTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class ParserProfileRow extends DataClass
    implements Insertable<ParserProfileRow> {
  /// UUID primary key.
  final String id;

  /// Monotonic profile version (`>= 1`).
  final int versionNo;

  /// Profile identifier/name.
  final String name;

  /// Serialized JSON column-mapping and format configuration.
  final String configJson;

  /// Active flag (`1` active, `0` inactive).
  final int isActive;

  /// UTC ISO-8601 creation timestamp.
  final String createdAt;
  const ParserProfileRow({
    required this.id,
    required this.versionNo,
    required this.name,
    required this.configJson,
    required this.isActive,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['version_no'] = Variable<int>(versionNo);
    map['name'] = Variable<String>(name);
    map['config_json'] = Variable<String>(configJson);
    map['is_active'] = Variable<int>(isActive);
    map['created_at'] = Variable<String>(createdAt);
    return map;
  }

  ParserProfilesCompanion toCompanion(bool nullToAbsent) {
    return ParserProfilesCompanion(
      id: Value(id),
      versionNo: Value(versionNo),
      name: Value(name),
      configJson: Value(configJson),
      isActive: Value(isActive),
      createdAt: Value(createdAt),
    );
  }

  factory ParserProfileRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ParserProfileRow(
      id: serializer.fromJson<String>(json['id']),
      versionNo: serializer.fromJson<int>(json['versionNo']),
      name: serializer.fromJson<String>(json['name']),
      configJson: serializer.fromJson<String>(json['configJson']),
      isActive: serializer.fromJson<int>(json['isActive']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'versionNo': serializer.toJson<int>(versionNo),
      'name': serializer.toJson<String>(name),
      'configJson': serializer.toJson<String>(configJson),
      'isActive': serializer.toJson<int>(isActive),
      'createdAt': serializer.toJson<String>(createdAt),
    };
  }

  ParserProfileRow copyWith({
    String? id,
    int? versionNo,
    String? name,
    String? configJson,
    int? isActive,
    String? createdAt,
  }) => ParserProfileRow(
    id: id ?? this.id,
    versionNo: versionNo ?? this.versionNo,
    name: name ?? this.name,
    configJson: configJson ?? this.configJson,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt ?? this.createdAt,
  );
  ParserProfileRow copyWithCompanion(ParserProfilesCompanion data) {
    return ParserProfileRow(
      id: data.id.present ? data.id.value : this.id,
      versionNo: data.versionNo.present ? data.versionNo.value : this.versionNo,
      name: data.name.present ? data.name.value : this.name,
      configJson: data.configJson.present
          ? data.configJson.value
          : this.configJson,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ParserProfileRow(')
          ..write('id: $id, ')
          ..write('versionNo: $versionNo, ')
          ..write('name: $name, ')
          ..write('configJson: $configJson, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, versionNo, name, configJson, isActive, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ParserProfileRow &&
          other.id == this.id &&
          other.versionNo == this.versionNo &&
          other.name == this.name &&
          other.configJson == this.configJson &&
          other.isActive == this.isActive &&
          other.createdAt == this.createdAt);
}

class ParserProfilesCompanion extends UpdateCompanion<ParserProfileRow> {
  final Value<String> id;
  final Value<int> versionNo;
  final Value<String> name;
  final Value<String> configJson;
  final Value<int> isActive;
  final Value<String> createdAt;
  final Value<int> rowid;
  const ParserProfilesCompanion({
    this.id = const Value.absent(),
    this.versionNo = const Value.absent(),
    this.name = const Value.absent(),
    this.configJson = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ParserProfilesCompanion.insert({
    required String id,
    required int versionNo,
    required String name,
    required String configJson,
    required int isActive,
    required String createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       versionNo = Value(versionNo),
       name = Value(name),
       configJson = Value(configJson),
       isActive = Value(isActive),
       createdAt = Value(createdAt);
  static Insertable<ParserProfileRow> custom({
    Expression<String>? id,
    Expression<int>? versionNo,
    Expression<String>? name,
    Expression<String>? configJson,
    Expression<int>? isActive,
    Expression<String>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (versionNo != null) 'version_no': versionNo,
      if (name != null) 'name': name,
      if (configJson != null) 'config_json': configJson,
      if (isActive != null) 'is_active': isActive,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ParserProfilesCompanion copyWith({
    Value<String>? id,
    Value<int>? versionNo,
    Value<String>? name,
    Value<String>? configJson,
    Value<int>? isActive,
    Value<String>? createdAt,
    Value<int>? rowid,
  }) {
    return ParserProfilesCompanion(
      id: id ?? this.id,
      versionNo: versionNo ?? this.versionNo,
      name: name ?? this.name,
      configJson: configJson ?? this.configJson,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (versionNo.present) {
      map['version_no'] = Variable<int>(versionNo.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (configJson.present) {
      map['config_json'] = Variable<String>(configJson.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<int>(isActive.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ParserProfilesCompanion(')
          ..write('id: $id, ')
          ..write('versionNo: $versionNo, ')
          ..write('name: $name, ')
          ..write('configJson: $configJson, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RunsTable extends Runs with TableInfo<$RunsTable, RunRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RunsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _runDateMeta = const VerificationMeta(
    'runDate',
  );
  @override
  late final GeneratedColumn<String> runDate = GeneratedColumn<String>(
    'run_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionNoMeta = const VerificationMeta(
    'versionNo',
  );
  @override
  late final GeneratedColumn<int> versionNo = GeneratedColumn<int>(
    'version_no',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>('version_no >= 1'),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>(
      "status IN ('draft', 'final', 'quarantined')",
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceSha256Meta = const VerificationMeta(
    'sourceSha256',
  );
  @override
  late final GeneratedColumn<String> sourceSha256 = GeneratedColumn<String>(
    'source_sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _outputSha256Meta = const VerificationMeta(
    'outputSha256',
  );
  @override
  late final GeneratedColumn<String> outputSha256 = GeneratedColumn<String>(
    'output_sha256',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _outputPathMeta = const VerificationMeta(
    'outputPath',
  );
  @override
  late final GeneratedColumn<String> outputPath = GeneratedColumn<String>(
    'output_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _archiveSourcePathMeta = const VerificationMeta(
    'archiveSourcePath',
  );
  @override
  late final GeneratedColumn<String> archiveSourcePath =
      GeneratedColumn<String>(
        'archive_source_path',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _archiveOutputPathMeta = const VerificationMeta(
    'archiveOutputPath',
  );
  @override
  late final GeneratedColumn<String> archiveOutputPath =
      GeneratedColumn<String>(
        'archive_output_path',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _parserProfileIdMeta = const VerificationMeta(
    'parserProfileId',
  );
  @override
  late final GeneratedColumn<String> parserProfileId = GeneratedColumn<String>(
    'parser_profile_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES parser_profiles (id)',
    ),
  );
  static const VerificationMeta _grandTotalMinorMeta = const VerificationMeta(
    'grandTotalMinor',
  );
  @override
  late final GeneratedColumn<int> grandTotalMinor = GeneratedColumn<int>(
    'grand_total_minor',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>(
      'grand_total_minor BETWEEN -1000000000000000000 AND 1000000000000000000',
    ),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rowsReadMeta = const VerificationMeta(
    'rowsRead',
  );
  @override
  late final GeneratedColumn<int> rowsRead = GeneratedColumn<int>(
    'rows_read',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>('rows_read >= 0'),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rowsApprovedMeta = const VerificationMeta(
    'rowsApproved',
  );
  @override
  late final GeneratedColumn<int> rowsApproved = GeneratedColumn<int>(
    'rows_approved',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>('rows_approved >= 0'),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _correctionReasonMeta = const VerificationMeta(
    'correctionReason',
  );
  @override
  late final GeneratedColumn<String> correctionReason = GeneratedColumn<String>(
    'correction_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _supersedesRunIdMeta = const VerificationMeta(
    'supersedesRunId',
  );
  @override
  late final GeneratedColumn<String> supersedesRunId = GeneratedColumn<String>(
    'supersedes_run_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES runs (id)',
    ),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _finalizedAtMeta = const VerificationMeta(
    'finalizedAt',
  );
  @override
  late final GeneratedColumn<String> finalizedAt = GeneratedColumn<String>(
    'finalized_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    runDate,
    versionNo,
    status,
    sourceSha256,
    outputSha256,
    outputPath,
    archiveSourcePath,
    archiveOutputPath,
    parserProfileId,
    grandTotalMinor,
    rowsRead,
    rowsApproved,
    correctionReason,
    supersedesRunId,
    createdAt,
    finalizedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'runs';
  @override
  VerificationContext validateIntegrity(
    Insertable<RunRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('run_date')) {
      context.handle(
        _runDateMeta,
        runDate.isAcceptableOrUnknown(data['run_date']!, _runDateMeta),
      );
    } else if (isInserting) {
      context.missing(_runDateMeta);
    }
    if (data.containsKey('version_no')) {
      context.handle(
        _versionNoMeta,
        versionNo.isAcceptableOrUnknown(data['version_no']!, _versionNoMeta),
      );
    } else if (isInserting) {
      context.missing(_versionNoMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('source_sha256')) {
      context.handle(
        _sourceSha256Meta,
        sourceSha256.isAcceptableOrUnknown(
          data['source_sha256']!,
          _sourceSha256Meta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourceSha256Meta);
    }
    if (data.containsKey('output_sha256')) {
      context.handle(
        _outputSha256Meta,
        outputSha256.isAcceptableOrUnknown(
          data['output_sha256']!,
          _outputSha256Meta,
        ),
      );
    }
    if (data.containsKey('output_path')) {
      context.handle(
        _outputPathMeta,
        outputPath.isAcceptableOrUnknown(data['output_path']!, _outputPathMeta),
      );
    }
    if (data.containsKey('archive_source_path')) {
      context.handle(
        _archiveSourcePathMeta,
        archiveSourcePath.isAcceptableOrUnknown(
          data['archive_source_path']!,
          _archiveSourcePathMeta,
        ),
      );
    }
    if (data.containsKey('archive_output_path')) {
      context.handle(
        _archiveOutputPathMeta,
        archiveOutputPath.isAcceptableOrUnknown(
          data['archive_output_path']!,
          _archiveOutputPathMeta,
        ),
      );
    }
    if (data.containsKey('parser_profile_id')) {
      context.handle(
        _parserProfileIdMeta,
        parserProfileId.isAcceptableOrUnknown(
          data['parser_profile_id']!,
          _parserProfileIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_parserProfileIdMeta);
    }
    if (data.containsKey('grand_total_minor')) {
      context.handle(
        _grandTotalMinorMeta,
        grandTotalMinor.isAcceptableOrUnknown(
          data['grand_total_minor']!,
          _grandTotalMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_grandTotalMinorMeta);
    }
    if (data.containsKey('rows_read')) {
      context.handle(
        _rowsReadMeta,
        rowsRead.isAcceptableOrUnknown(data['rows_read']!, _rowsReadMeta),
      );
    } else if (isInserting) {
      context.missing(_rowsReadMeta);
    }
    if (data.containsKey('rows_approved')) {
      context.handle(
        _rowsApprovedMeta,
        rowsApproved.isAcceptableOrUnknown(
          data['rows_approved']!,
          _rowsApprovedMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_rowsApprovedMeta);
    }
    if (data.containsKey('correction_reason')) {
      context.handle(
        _correctionReasonMeta,
        correctionReason.isAcceptableOrUnknown(
          data['correction_reason']!,
          _correctionReasonMeta,
        ),
      );
    }
    if (data.containsKey('supersedes_run_id')) {
      context.handle(
        _supersedesRunIdMeta,
        supersedesRunId.isAcceptableOrUnknown(
          data['supersedes_run_id']!,
          _supersedesRunIdMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('finalized_at')) {
      context.handle(
        _finalizedAtMeta,
        finalizedAt.isAcceptableOrUnknown(
          data['finalized_at']!,
          _finalizedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {runDate, versionNo},
  ];
  @override
  RunRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RunRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      runDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}run_date'],
      )!,
      versionNo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version_no'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      sourceSha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_sha256'],
      )!,
      outputSha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}output_sha256'],
      ),
      outputPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}output_path'],
      ),
      archiveSourcePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}archive_source_path'],
      ),
      archiveOutputPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}archive_output_path'],
      ),
      parserProfileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parser_profile_id'],
      )!,
      grandTotalMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}grand_total_minor'],
      )!,
      rowsRead: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rows_read'],
      )!,
      rowsApproved: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rows_approved'],
      )!,
      correctionReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}correction_reason'],
      ),
      supersedesRunId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}supersedes_run_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      finalizedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}finalized_at'],
      ),
    );
  }

  @override
  $RunsTable createAlias(String alias) {
    return $RunsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class RunRecord extends DataClass implements Insertable<RunRecord> {
  /// UUID primary key.
  final String id;

  /// Strict `YYYY-MM-DD` run date.
  final String runDate;

  /// Daily version number (`>= 1`), unique per `run_date`.
  final int versionNo;

  /// Lifecycle status: `draft`, `final`, or `quarantined`.
  final String status;

  /// SHA-256 hex digest of the copied source `.xlsx`.
  final String sourceSha256;

  /// SHA-256 hex digest of the exported `.xlsx` (populated on finalization).
  final String? outputSha256;

  /// Exported `.xlsx` file path.
  final String? outputPath;

  /// Read-only archive path for the source `.xlsx`.
  final String? archiveSourcePath;

  /// Read-only archive path for the exported `.xlsx`.
  final String? archiveOutputPath;

  /// Parser profile version used for this run.
  final String parserProfileId;

  /// Grand total in integer minor units (cents).
  final int grandTotalMinor;

  /// Total data rows read from source (`>= 0`).
  final int rowsRead;

  /// Total approved rows included in ranking (`>= 0`).
  final int rowsApproved;

  /// Optional reason when this run is a corrected version.
  final String? correctionReason;

  /// Optional ID of the prior run superseded by this corrected version.
  final String? supersedesRunId;

  /// UTC ISO-8601 creation timestamp.
  final String createdAt;

  /// UTC ISO-8601 finalization timestamp.
  final String? finalizedAt;
  const RunRecord({
    required this.id,
    required this.runDate,
    required this.versionNo,
    required this.status,
    required this.sourceSha256,
    this.outputSha256,
    this.outputPath,
    this.archiveSourcePath,
    this.archiveOutputPath,
    required this.parserProfileId,
    required this.grandTotalMinor,
    required this.rowsRead,
    required this.rowsApproved,
    this.correctionReason,
    this.supersedesRunId,
    required this.createdAt,
    this.finalizedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['run_date'] = Variable<String>(runDate);
    map['version_no'] = Variable<int>(versionNo);
    map['status'] = Variable<String>(status);
    map['source_sha256'] = Variable<String>(sourceSha256);
    if (!nullToAbsent || outputSha256 != null) {
      map['output_sha256'] = Variable<String>(outputSha256);
    }
    if (!nullToAbsent || outputPath != null) {
      map['output_path'] = Variable<String>(outputPath);
    }
    if (!nullToAbsent || archiveSourcePath != null) {
      map['archive_source_path'] = Variable<String>(archiveSourcePath);
    }
    if (!nullToAbsent || archiveOutputPath != null) {
      map['archive_output_path'] = Variable<String>(archiveOutputPath);
    }
    map['parser_profile_id'] = Variable<String>(parserProfileId);
    map['grand_total_minor'] = Variable<int>(grandTotalMinor);
    map['rows_read'] = Variable<int>(rowsRead);
    map['rows_approved'] = Variable<int>(rowsApproved);
    if (!nullToAbsent || correctionReason != null) {
      map['correction_reason'] = Variable<String>(correctionReason);
    }
    if (!nullToAbsent || supersedesRunId != null) {
      map['supersedes_run_id'] = Variable<String>(supersedesRunId);
    }
    map['created_at'] = Variable<String>(createdAt);
    if (!nullToAbsent || finalizedAt != null) {
      map['finalized_at'] = Variable<String>(finalizedAt);
    }
    return map;
  }

  RunsCompanion toCompanion(bool nullToAbsent) {
    return RunsCompanion(
      id: Value(id),
      runDate: Value(runDate),
      versionNo: Value(versionNo),
      status: Value(status),
      sourceSha256: Value(sourceSha256),
      outputSha256: outputSha256 == null && nullToAbsent
          ? const Value.absent()
          : Value(outputSha256),
      outputPath: outputPath == null && nullToAbsent
          ? const Value.absent()
          : Value(outputPath),
      archiveSourcePath: archiveSourcePath == null && nullToAbsent
          ? const Value.absent()
          : Value(archiveSourcePath),
      archiveOutputPath: archiveOutputPath == null && nullToAbsent
          ? const Value.absent()
          : Value(archiveOutputPath),
      parserProfileId: Value(parserProfileId),
      grandTotalMinor: Value(grandTotalMinor),
      rowsRead: Value(rowsRead),
      rowsApproved: Value(rowsApproved),
      correctionReason: correctionReason == null && nullToAbsent
          ? const Value.absent()
          : Value(correctionReason),
      supersedesRunId: supersedesRunId == null && nullToAbsent
          ? const Value.absent()
          : Value(supersedesRunId),
      createdAt: Value(createdAt),
      finalizedAt: finalizedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(finalizedAt),
    );
  }

  factory RunRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RunRecord(
      id: serializer.fromJson<String>(json['id']),
      runDate: serializer.fromJson<String>(json['runDate']),
      versionNo: serializer.fromJson<int>(json['versionNo']),
      status: serializer.fromJson<String>(json['status']),
      sourceSha256: serializer.fromJson<String>(json['sourceSha256']),
      outputSha256: serializer.fromJson<String?>(json['outputSha256']),
      outputPath: serializer.fromJson<String?>(json['outputPath']),
      archiveSourcePath: serializer.fromJson<String?>(
        json['archiveSourcePath'],
      ),
      archiveOutputPath: serializer.fromJson<String?>(
        json['archiveOutputPath'],
      ),
      parserProfileId: serializer.fromJson<String>(json['parserProfileId']),
      grandTotalMinor: serializer.fromJson<int>(json['grandTotalMinor']),
      rowsRead: serializer.fromJson<int>(json['rowsRead']),
      rowsApproved: serializer.fromJson<int>(json['rowsApproved']),
      correctionReason: serializer.fromJson<String?>(json['correctionReason']),
      supersedesRunId: serializer.fromJson<String?>(json['supersedesRunId']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
      finalizedAt: serializer.fromJson<String?>(json['finalizedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'runDate': serializer.toJson<String>(runDate),
      'versionNo': serializer.toJson<int>(versionNo),
      'status': serializer.toJson<String>(status),
      'sourceSha256': serializer.toJson<String>(sourceSha256),
      'outputSha256': serializer.toJson<String?>(outputSha256),
      'outputPath': serializer.toJson<String?>(outputPath),
      'archiveSourcePath': serializer.toJson<String?>(archiveSourcePath),
      'archiveOutputPath': serializer.toJson<String?>(archiveOutputPath),
      'parserProfileId': serializer.toJson<String>(parserProfileId),
      'grandTotalMinor': serializer.toJson<int>(grandTotalMinor),
      'rowsRead': serializer.toJson<int>(rowsRead),
      'rowsApproved': serializer.toJson<int>(rowsApproved),
      'correctionReason': serializer.toJson<String?>(correctionReason),
      'supersedesRunId': serializer.toJson<String?>(supersedesRunId),
      'createdAt': serializer.toJson<String>(createdAt),
      'finalizedAt': serializer.toJson<String?>(finalizedAt),
    };
  }

  RunRecord copyWith({
    String? id,
    String? runDate,
    int? versionNo,
    String? status,
    String? sourceSha256,
    Value<String?> outputSha256 = const Value.absent(),
    Value<String?> outputPath = const Value.absent(),
    Value<String?> archiveSourcePath = const Value.absent(),
    Value<String?> archiveOutputPath = const Value.absent(),
    String? parserProfileId,
    int? grandTotalMinor,
    int? rowsRead,
    int? rowsApproved,
    Value<String?> correctionReason = const Value.absent(),
    Value<String?> supersedesRunId = const Value.absent(),
    String? createdAt,
    Value<String?> finalizedAt = const Value.absent(),
  }) => RunRecord(
    id: id ?? this.id,
    runDate: runDate ?? this.runDate,
    versionNo: versionNo ?? this.versionNo,
    status: status ?? this.status,
    sourceSha256: sourceSha256 ?? this.sourceSha256,
    outputSha256: outputSha256.present ? outputSha256.value : this.outputSha256,
    outputPath: outputPath.present ? outputPath.value : this.outputPath,
    archiveSourcePath: archiveSourcePath.present
        ? archiveSourcePath.value
        : this.archiveSourcePath,
    archiveOutputPath: archiveOutputPath.present
        ? archiveOutputPath.value
        : this.archiveOutputPath,
    parserProfileId: parserProfileId ?? this.parserProfileId,
    grandTotalMinor: grandTotalMinor ?? this.grandTotalMinor,
    rowsRead: rowsRead ?? this.rowsRead,
    rowsApproved: rowsApproved ?? this.rowsApproved,
    correctionReason: correctionReason.present
        ? correctionReason.value
        : this.correctionReason,
    supersedesRunId: supersedesRunId.present
        ? supersedesRunId.value
        : this.supersedesRunId,
    createdAt: createdAt ?? this.createdAt,
    finalizedAt: finalizedAt.present ? finalizedAt.value : this.finalizedAt,
  );
  RunRecord copyWithCompanion(RunsCompanion data) {
    return RunRecord(
      id: data.id.present ? data.id.value : this.id,
      runDate: data.runDate.present ? data.runDate.value : this.runDate,
      versionNo: data.versionNo.present ? data.versionNo.value : this.versionNo,
      status: data.status.present ? data.status.value : this.status,
      sourceSha256: data.sourceSha256.present
          ? data.sourceSha256.value
          : this.sourceSha256,
      outputSha256: data.outputSha256.present
          ? data.outputSha256.value
          : this.outputSha256,
      outputPath: data.outputPath.present
          ? data.outputPath.value
          : this.outputPath,
      archiveSourcePath: data.archiveSourcePath.present
          ? data.archiveSourcePath.value
          : this.archiveSourcePath,
      archiveOutputPath: data.archiveOutputPath.present
          ? data.archiveOutputPath.value
          : this.archiveOutputPath,
      parserProfileId: data.parserProfileId.present
          ? data.parserProfileId.value
          : this.parserProfileId,
      grandTotalMinor: data.grandTotalMinor.present
          ? data.grandTotalMinor.value
          : this.grandTotalMinor,
      rowsRead: data.rowsRead.present ? data.rowsRead.value : this.rowsRead,
      rowsApproved: data.rowsApproved.present
          ? data.rowsApproved.value
          : this.rowsApproved,
      correctionReason: data.correctionReason.present
          ? data.correctionReason.value
          : this.correctionReason,
      supersedesRunId: data.supersedesRunId.present
          ? data.supersedesRunId.value
          : this.supersedesRunId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      finalizedAt: data.finalizedAt.present
          ? data.finalizedAt.value
          : this.finalizedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RunRecord(')
          ..write('id: $id, ')
          ..write('runDate: $runDate, ')
          ..write('versionNo: $versionNo, ')
          ..write('status: $status, ')
          ..write('sourceSha256: $sourceSha256, ')
          ..write('outputSha256: $outputSha256, ')
          ..write('outputPath: $outputPath, ')
          ..write('archiveSourcePath: $archiveSourcePath, ')
          ..write('archiveOutputPath: $archiveOutputPath, ')
          ..write('parserProfileId: $parserProfileId, ')
          ..write('grandTotalMinor: $grandTotalMinor, ')
          ..write('rowsRead: $rowsRead, ')
          ..write('rowsApproved: $rowsApproved, ')
          ..write('correctionReason: $correctionReason, ')
          ..write('supersedesRunId: $supersedesRunId, ')
          ..write('createdAt: $createdAt, ')
          ..write('finalizedAt: $finalizedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    runDate,
    versionNo,
    status,
    sourceSha256,
    outputSha256,
    outputPath,
    archiveSourcePath,
    archiveOutputPath,
    parserProfileId,
    grandTotalMinor,
    rowsRead,
    rowsApproved,
    correctionReason,
    supersedesRunId,
    createdAt,
    finalizedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RunRecord &&
          other.id == this.id &&
          other.runDate == this.runDate &&
          other.versionNo == this.versionNo &&
          other.status == this.status &&
          other.sourceSha256 == this.sourceSha256 &&
          other.outputSha256 == this.outputSha256 &&
          other.outputPath == this.outputPath &&
          other.archiveSourcePath == this.archiveSourcePath &&
          other.archiveOutputPath == this.archiveOutputPath &&
          other.parserProfileId == this.parserProfileId &&
          other.grandTotalMinor == this.grandTotalMinor &&
          other.rowsRead == this.rowsRead &&
          other.rowsApproved == this.rowsApproved &&
          other.correctionReason == this.correctionReason &&
          other.supersedesRunId == this.supersedesRunId &&
          other.createdAt == this.createdAt &&
          other.finalizedAt == this.finalizedAt);
}

class RunsCompanion extends UpdateCompanion<RunRecord> {
  final Value<String> id;
  final Value<String> runDate;
  final Value<int> versionNo;
  final Value<String> status;
  final Value<String> sourceSha256;
  final Value<String?> outputSha256;
  final Value<String?> outputPath;
  final Value<String?> archiveSourcePath;
  final Value<String?> archiveOutputPath;
  final Value<String> parserProfileId;
  final Value<int> grandTotalMinor;
  final Value<int> rowsRead;
  final Value<int> rowsApproved;
  final Value<String?> correctionReason;
  final Value<String?> supersedesRunId;
  final Value<String> createdAt;
  final Value<String?> finalizedAt;
  final Value<int> rowid;
  const RunsCompanion({
    this.id = const Value.absent(),
    this.runDate = const Value.absent(),
    this.versionNo = const Value.absent(),
    this.status = const Value.absent(),
    this.sourceSha256 = const Value.absent(),
    this.outputSha256 = const Value.absent(),
    this.outputPath = const Value.absent(),
    this.archiveSourcePath = const Value.absent(),
    this.archiveOutputPath = const Value.absent(),
    this.parserProfileId = const Value.absent(),
    this.grandTotalMinor = const Value.absent(),
    this.rowsRead = const Value.absent(),
    this.rowsApproved = const Value.absent(),
    this.correctionReason = const Value.absent(),
    this.supersedesRunId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.finalizedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RunsCompanion.insert({
    required String id,
    required String runDate,
    required int versionNo,
    required String status,
    required String sourceSha256,
    this.outputSha256 = const Value.absent(),
    this.outputPath = const Value.absent(),
    this.archiveSourcePath = const Value.absent(),
    this.archiveOutputPath = const Value.absent(),
    required String parserProfileId,
    required int grandTotalMinor,
    required int rowsRead,
    required int rowsApproved,
    this.correctionReason = const Value.absent(),
    this.supersedesRunId = const Value.absent(),
    required String createdAt,
    this.finalizedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       runDate = Value(runDate),
       versionNo = Value(versionNo),
       status = Value(status),
       sourceSha256 = Value(sourceSha256),
       parserProfileId = Value(parserProfileId),
       grandTotalMinor = Value(grandTotalMinor),
       rowsRead = Value(rowsRead),
       rowsApproved = Value(rowsApproved),
       createdAt = Value(createdAt);
  static Insertable<RunRecord> custom({
    Expression<String>? id,
    Expression<String>? runDate,
    Expression<int>? versionNo,
    Expression<String>? status,
    Expression<String>? sourceSha256,
    Expression<String>? outputSha256,
    Expression<String>? outputPath,
    Expression<String>? archiveSourcePath,
    Expression<String>? archiveOutputPath,
    Expression<String>? parserProfileId,
    Expression<int>? grandTotalMinor,
    Expression<int>? rowsRead,
    Expression<int>? rowsApproved,
    Expression<String>? correctionReason,
    Expression<String>? supersedesRunId,
    Expression<String>? createdAt,
    Expression<String>? finalizedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (runDate != null) 'run_date': runDate,
      if (versionNo != null) 'version_no': versionNo,
      if (status != null) 'status': status,
      if (sourceSha256 != null) 'source_sha256': sourceSha256,
      if (outputSha256 != null) 'output_sha256': outputSha256,
      if (outputPath != null) 'output_path': outputPath,
      if (archiveSourcePath != null) 'archive_source_path': archiveSourcePath,
      if (archiveOutputPath != null) 'archive_output_path': archiveOutputPath,
      if (parserProfileId != null) 'parser_profile_id': parserProfileId,
      if (grandTotalMinor != null) 'grand_total_minor': grandTotalMinor,
      if (rowsRead != null) 'rows_read': rowsRead,
      if (rowsApproved != null) 'rows_approved': rowsApproved,
      if (correctionReason != null) 'correction_reason': correctionReason,
      if (supersedesRunId != null) 'supersedes_run_id': supersedesRunId,
      if (createdAt != null) 'created_at': createdAt,
      if (finalizedAt != null) 'finalized_at': finalizedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RunsCompanion copyWith({
    Value<String>? id,
    Value<String>? runDate,
    Value<int>? versionNo,
    Value<String>? status,
    Value<String>? sourceSha256,
    Value<String?>? outputSha256,
    Value<String?>? outputPath,
    Value<String?>? archiveSourcePath,
    Value<String?>? archiveOutputPath,
    Value<String>? parserProfileId,
    Value<int>? grandTotalMinor,
    Value<int>? rowsRead,
    Value<int>? rowsApproved,
    Value<String?>? correctionReason,
    Value<String?>? supersedesRunId,
    Value<String>? createdAt,
    Value<String?>? finalizedAt,
    Value<int>? rowid,
  }) {
    return RunsCompanion(
      id: id ?? this.id,
      runDate: runDate ?? this.runDate,
      versionNo: versionNo ?? this.versionNo,
      status: status ?? this.status,
      sourceSha256: sourceSha256 ?? this.sourceSha256,
      outputSha256: outputSha256 ?? this.outputSha256,
      outputPath: outputPath ?? this.outputPath,
      archiveSourcePath: archiveSourcePath ?? this.archiveSourcePath,
      archiveOutputPath: archiveOutputPath ?? this.archiveOutputPath,
      parserProfileId: parserProfileId ?? this.parserProfileId,
      grandTotalMinor: grandTotalMinor ?? this.grandTotalMinor,
      rowsRead: rowsRead ?? this.rowsRead,
      rowsApproved: rowsApproved ?? this.rowsApproved,
      correctionReason: correctionReason ?? this.correctionReason,
      supersedesRunId: supersedesRunId ?? this.supersedesRunId,
      createdAt: createdAt ?? this.createdAt,
      finalizedAt: finalizedAt ?? this.finalizedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (runDate.present) {
      map['run_date'] = Variable<String>(runDate.value);
    }
    if (versionNo.present) {
      map['version_no'] = Variable<int>(versionNo.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (sourceSha256.present) {
      map['source_sha256'] = Variable<String>(sourceSha256.value);
    }
    if (outputSha256.present) {
      map['output_sha256'] = Variable<String>(outputSha256.value);
    }
    if (outputPath.present) {
      map['output_path'] = Variable<String>(outputPath.value);
    }
    if (archiveSourcePath.present) {
      map['archive_source_path'] = Variable<String>(archiveSourcePath.value);
    }
    if (archiveOutputPath.present) {
      map['archive_output_path'] = Variable<String>(archiveOutputPath.value);
    }
    if (parserProfileId.present) {
      map['parser_profile_id'] = Variable<String>(parserProfileId.value);
    }
    if (grandTotalMinor.present) {
      map['grand_total_minor'] = Variable<int>(grandTotalMinor.value);
    }
    if (rowsRead.present) {
      map['rows_read'] = Variable<int>(rowsRead.value);
    }
    if (rowsApproved.present) {
      map['rows_approved'] = Variable<int>(rowsApproved.value);
    }
    if (correctionReason.present) {
      map['correction_reason'] = Variable<String>(correctionReason.value);
    }
    if (supersedesRunId.present) {
      map['supersedes_run_id'] = Variable<String>(supersedesRunId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (finalizedAt.present) {
      map['finalized_at'] = Variable<String>(finalizedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RunsCompanion(')
          ..write('id: $id, ')
          ..write('runDate: $runDate, ')
          ..write('versionNo: $versionNo, ')
          ..write('status: $status, ')
          ..write('sourceSha256: $sourceSha256, ')
          ..write('outputSha256: $outputSha256, ')
          ..write('outputPath: $outputPath, ')
          ..write('archiveSourcePath: $archiveSourcePath, ')
          ..write('archiveOutputPath: $archiveOutputPath, ')
          ..write('parserProfileId: $parserProfileId, ')
          ..write('grandTotalMinor: $grandTotalMinor, ')
          ..write('rowsRead: $rowsRead, ')
          ..write('rowsApproved: $rowsApproved, ')
          ..write('correctionReason: $correctionReason, ')
          ..write('supersedesRunId: $supersedesRunId, ')
          ..write('createdAt: $createdAt, ')
          ..write('finalizedAt: $finalizedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RunRowsTable extends RunRows
    with TableInfo<$RunRowsTable, RunRowRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RunRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _runIdMeta = const VerificationMeta('runId');
  @override
  late final GeneratedColumn<String> runId = GeneratedColumn<String>(
    'run_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES runs (id)',
    ),
  );
  static const VerificationMeta _employeeIdMeta = const VerificationMeta(
    'employeeId',
  );
  @override
  late final GeneratedColumn<String> employeeId = GeneratedColumn<String>(
    'employee_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES employees (id)',
    ),
  );
  static const VerificationMeta _employeeNameSnapshotMeta =
      const VerificationMeta('employeeNameSnapshot');
  @override
  late final GeneratedColumn<String> employeeNameSnapshot =
      GeneratedColumn<String>(
        'employee_name_snapshot',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _rankMeta = const VerificationMeta('rank');
  @override
  late final GeneratedColumn<int> rank = GeneratedColumn<int>(
    'rank',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>('rank >= 1'),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalMinorMeta = const VerificationMeta(
    'totalMinor',
  );
  @override
  late final GeneratedColumn<int> totalMinor = GeneratedColumn<int>(
    'total_minor',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>(
      'total_minor BETWEEN -1000000000000000000 AND 1000000000000000000',
    ),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _approvedRowCountMeta = const VerificationMeta(
    'approvedRowCount',
  );
  @override
  late final GeneratedColumn<int> approvedRowCount = GeneratedColumn<int>(
    'approved_row_count',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>('approved_row_count >= 0'),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isActiveSnapshotMeta = const VerificationMeta(
    'isActiveSnapshot',
  );
  @override
  late final GeneratedColumn<int> isActiveSnapshot = GeneratedColumn<int>(
    'is_active_snapshot',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>('is_active_snapshot IN (0, 1)'),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    runId,
    employeeId,
    employeeNameSnapshot,
    rank,
    totalMinor,
    approvedRowCount,
    isActiveSnapshot,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'run_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<RunRowRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('run_id')) {
      context.handle(
        _runIdMeta,
        runId.isAcceptableOrUnknown(data['run_id']!, _runIdMeta),
      );
    } else if (isInserting) {
      context.missing(_runIdMeta);
    }
    if (data.containsKey('employee_id')) {
      context.handle(
        _employeeIdMeta,
        employeeId.isAcceptableOrUnknown(data['employee_id']!, _employeeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_employeeIdMeta);
    }
    if (data.containsKey('employee_name_snapshot')) {
      context.handle(
        _employeeNameSnapshotMeta,
        employeeNameSnapshot.isAcceptableOrUnknown(
          data['employee_name_snapshot']!,
          _employeeNameSnapshotMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_employeeNameSnapshotMeta);
    }
    if (data.containsKey('rank')) {
      context.handle(
        _rankMeta,
        rank.isAcceptableOrUnknown(data['rank']!, _rankMeta),
      );
    } else if (isInserting) {
      context.missing(_rankMeta);
    }
    if (data.containsKey('total_minor')) {
      context.handle(
        _totalMinorMeta,
        totalMinor.isAcceptableOrUnknown(data['total_minor']!, _totalMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_totalMinorMeta);
    }
    if (data.containsKey('approved_row_count')) {
      context.handle(
        _approvedRowCountMeta,
        approvedRowCount.isAcceptableOrUnknown(
          data['approved_row_count']!,
          _approvedRowCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_approvedRowCountMeta);
    }
    if (data.containsKey('is_active_snapshot')) {
      context.handle(
        _isActiveSnapshotMeta,
        isActiveSnapshot.isAcceptableOrUnknown(
          data['is_active_snapshot']!,
          _isActiveSnapshotMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_isActiveSnapshotMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RunRowRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RunRowRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      runId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}run_id'],
      )!,
      employeeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}employee_id'],
      )!,
      employeeNameSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}employee_name_snapshot'],
      )!,
      rank: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rank'],
      )!,
      totalMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_minor'],
      )!,
      approvedRowCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}approved_row_count'],
      )!,
      isActiveSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_active_snapshot'],
      )!,
    );
  }

  @override
  $RunRowsTable createAlias(String alias) {
    return $RunRowsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class RunRowRecord extends DataClass implements Insertable<RunRowRecord> {
  /// UUID primary key.
  final String id;

  /// Parent run ID.
  final String runId;

  /// Employee ID.
  final String employeeId;

  /// Employee display name snapshot at run time.
  final String employeeNameSnapshot;

  /// Competition rank (`>= 1`).
  final int rank;

  /// Employee total in integer minor units (cents).
  final int totalMinor;

  /// Number of approved sales rows aggregated (`>= 0`).
  final int approvedRowCount;

  /// Employee active status snapshot at run time (`1` active, `0` inactive).
  final int isActiveSnapshot;
  const RunRowRecord({
    required this.id,
    required this.runId,
    required this.employeeId,
    required this.employeeNameSnapshot,
    required this.rank,
    required this.totalMinor,
    required this.approvedRowCount,
    required this.isActiveSnapshot,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['run_id'] = Variable<String>(runId);
    map['employee_id'] = Variable<String>(employeeId);
    map['employee_name_snapshot'] = Variable<String>(employeeNameSnapshot);
    map['rank'] = Variable<int>(rank);
    map['total_minor'] = Variable<int>(totalMinor);
    map['approved_row_count'] = Variable<int>(approvedRowCount);
    map['is_active_snapshot'] = Variable<int>(isActiveSnapshot);
    return map;
  }

  RunRowsCompanion toCompanion(bool nullToAbsent) {
    return RunRowsCompanion(
      id: Value(id),
      runId: Value(runId),
      employeeId: Value(employeeId),
      employeeNameSnapshot: Value(employeeNameSnapshot),
      rank: Value(rank),
      totalMinor: Value(totalMinor),
      approvedRowCount: Value(approvedRowCount),
      isActiveSnapshot: Value(isActiveSnapshot),
    );
  }

  factory RunRowRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RunRowRecord(
      id: serializer.fromJson<String>(json['id']),
      runId: serializer.fromJson<String>(json['runId']),
      employeeId: serializer.fromJson<String>(json['employeeId']),
      employeeNameSnapshot: serializer.fromJson<String>(
        json['employeeNameSnapshot'],
      ),
      rank: serializer.fromJson<int>(json['rank']),
      totalMinor: serializer.fromJson<int>(json['totalMinor']),
      approvedRowCount: serializer.fromJson<int>(json['approvedRowCount']),
      isActiveSnapshot: serializer.fromJson<int>(json['isActiveSnapshot']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'runId': serializer.toJson<String>(runId),
      'employeeId': serializer.toJson<String>(employeeId),
      'employeeNameSnapshot': serializer.toJson<String>(employeeNameSnapshot),
      'rank': serializer.toJson<int>(rank),
      'totalMinor': serializer.toJson<int>(totalMinor),
      'approvedRowCount': serializer.toJson<int>(approvedRowCount),
      'isActiveSnapshot': serializer.toJson<int>(isActiveSnapshot),
    };
  }

  RunRowRecord copyWith({
    String? id,
    String? runId,
    String? employeeId,
    String? employeeNameSnapshot,
    int? rank,
    int? totalMinor,
    int? approvedRowCount,
    int? isActiveSnapshot,
  }) => RunRowRecord(
    id: id ?? this.id,
    runId: runId ?? this.runId,
    employeeId: employeeId ?? this.employeeId,
    employeeNameSnapshot: employeeNameSnapshot ?? this.employeeNameSnapshot,
    rank: rank ?? this.rank,
    totalMinor: totalMinor ?? this.totalMinor,
    approvedRowCount: approvedRowCount ?? this.approvedRowCount,
    isActiveSnapshot: isActiveSnapshot ?? this.isActiveSnapshot,
  );
  RunRowRecord copyWithCompanion(RunRowsCompanion data) {
    return RunRowRecord(
      id: data.id.present ? data.id.value : this.id,
      runId: data.runId.present ? data.runId.value : this.runId,
      employeeId: data.employeeId.present
          ? data.employeeId.value
          : this.employeeId,
      employeeNameSnapshot: data.employeeNameSnapshot.present
          ? data.employeeNameSnapshot.value
          : this.employeeNameSnapshot,
      rank: data.rank.present ? data.rank.value : this.rank,
      totalMinor: data.totalMinor.present
          ? data.totalMinor.value
          : this.totalMinor,
      approvedRowCount: data.approvedRowCount.present
          ? data.approvedRowCount.value
          : this.approvedRowCount,
      isActiveSnapshot: data.isActiveSnapshot.present
          ? data.isActiveSnapshot.value
          : this.isActiveSnapshot,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RunRowRecord(')
          ..write('id: $id, ')
          ..write('runId: $runId, ')
          ..write('employeeId: $employeeId, ')
          ..write('employeeNameSnapshot: $employeeNameSnapshot, ')
          ..write('rank: $rank, ')
          ..write('totalMinor: $totalMinor, ')
          ..write('approvedRowCount: $approvedRowCount, ')
          ..write('isActiveSnapshot: $isActiveSnapshot')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    runId,
    employeeId,
    employeeNameSnapshot,
    rank,
    totalMinor,
    approvedRowCount,
    isActiveSnapshot,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RunRowRecord &&
          other.id == this.id &&
          other.runId == this.runId &&
          other.employeeId == this.employeeId &&
          other.employeeNameSnapshot == this.employeeNameSnapshot &&
          other.rank == this.rank &&
          other.totalMinor == this.totalMinor &&
          other.approvedRowCount == this.approvedRowCount &&
          other.isActiveSnapshot == this.isActiveSnapshot);
}

class RunRowsCompanion extends UpdateCompanion<RunRowRecord> {
  final Value<String> id;
  final Value<String> runId;
  final Value<String> employeeId;
  final Value<String> employeeNameSnapshot;
  final Value<int> rank;
  final Value<int> totalMinor;
  final Value<int> approvedRowCount;
  final Value<int> isActiveSnapshot;
  final Value<int> rowid;
  const RunRowsCompanion({
    this.id = const Value.absent(),
    this.runId = const Value.absent(),
    this.employeeId = const Value.absent(),
    this.employeeNameSnapshot = const Value.absent(),
    this.rank = const Value.absent(),
    this.totalMinor = const Value.absent(),
    this.approvedRowCount = const Value.absent(),
    this.isActiveSnapshot = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RunRowsCompanion.insert({
    required String id,
    required String runId,
    required String employeeId,
    required String employeeNameSnapshot,
    required int rank,
    required int totalMinor,
    required int approvedRowCount,
    required int isActiveSnapshot,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       runId = Value(runId),
       employeeId = Value(employeeId),
       employeeNameSnapshot = Value(employeeNameSnapshot),
       rank = Value(rank),
       totalMinor = Value(totalMinor),
       approvedRowCount = Value(approvedRowCount),
       isActiveSnapshot = Value(isActiveSnapshot);
  static Insertable<RunRowRecord> custom({
    Expression<String>? id,
    Expression<String>? runId,
    Expression<String>? employeeId,
    Expression<String>? employeeNameSnapshot,
    Expression<int>? rank,
    Expression<int>? totalMinor,
    Expression<int>? approvedRowCount,
    Expression<int>? isActiveSnapshot,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (runId != null) 'run_id': runId,
      if (employeeId != null) 'employee_id': employeeId,
      if (employeeNameSnapshot != null)
        'employee_name_snapshot': employeeNameSnapshot,
      if (rank != null) 'rank': rank,
      if (totalMinor != null) 'total_minor': totalMinor,
      if (approvedRowCount != null) 'approved_row_count': approvedRowCount,
      if (isActiveSnapshot != null) 'is_active_snapshot': isActiveSnapshot,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RunRowsCompanion copyWith({
    Value<String>? id,
    Value<String>? runId,
    Value<String>? employeeId,
    Value<String>? employeeNameSnapshot,
    Value<int>? rank,
    Value<int>? totalMinor,
    Value<int>? approvedRowCount,
    Value<int>? isActiveSnapshot,
    Value<int>? rowid,
  }) {
    return RunRowsCompanion(
      id: id ?? this.id,
      runId: runId ?? this.runId,
      employeeId: employeeId ?? this.employeeId,
      employeeNameSnapshot: employeeNameSnapshot ?? this.employeeNameSnapshot,
      rank: rank ?? this.rank,
      totalMinor: totalMinor ?? this.totalMinor,
      approvedRowCount: approvedRowCount ?? this.approvedRowCount,
      isActiveSnapshot: isActiveSnapshot ?? this.isActiveSnapshot,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (runId.present) {
      map['run_id'] = Variable<String>(runId.value);
    }
    if (employeeId.present) {
      map['employee_id'] = Variable<String>(employeeId.value);
    }
    if (employeeNameSnapshot.present) {
      map['employee_name_snapshot'] = Variable<String>(
        employeeNameSnapshot.value,
      );
    }
    if (rank.present) {
      map['rank'] = Variable<int>(rank.value);
    }
    if (totalMinor.present) {
      map['total_minor'] = Variable<int>(totalMinor.value);
    }
    if (approvedRowCount.present) {
      map['approved_row_count'] = Variable<int>(approvedRowCount.value);
    }
    if (isActiveSnapshot.present) {
      map['is_active_snapshot'] = Variable<int>(isActiveSnapshot.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RunRowsCompanion(')
          ..write('id: $id, ')
          ..write('runId: $runId, ')
          ..write('employeeId: $employeeId, ')
          ..write('employeeNameSnapshot: $employeeNameSnapshot, ')
          ..write('rank: $rank, ')
          ..write('totalMinor: $totalMinor, ')
          ..write('approvedRowCount: $approvedRowCount, ')
          ..write('isActiveSnapshot: $isActiveSnapshot, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RunIssuesTable extends RunIssues
    with TableInfo<$RunIssuesTable, RunIssueRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RunIssuesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _runIdMeta = const VerificationMeta('runId');
  @override
  late final GeneratedColumn<String> runId = GeneratedColumn<String>(
    'run_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES runs (id)',
    ),
  );
  static const VerificationMeta _issueCodeMeta = const VerificationMeta(
    'issueCode',
  );
  @override
  late final GeneratedColumn<String> issueCode = GeneratedColumn<String>(
    'issue_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _severityMeta = const VerificationMeta(
    'severity',
  );
  @override
  late final GeneratedColumn<String> severity = GeneratedColumn<String>(
    'severity',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>(
      "severity IN ('blocking', 'needs_confirmation', 'info')",
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _locationJsonMeta = const VerificationMeta(
    'locationJson',
  );
  @override
  late final GeneratedColumn<String> locationJson = GeneratedColumn<String>(
    'location_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _paramsJsonMeta = const VerificationMeta(
    'paramsJson',
  );
  @override
  late final GeneratedColumn<String> paramsJson = GeneratedColumn<String>(
    'params_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _confirmedMeta = const VerificationMeta(
    'confirmed',
  );
  @override
  late final GeneratedColumn<int> confirmed = GeneratedColumn<int>(
    'confirmed',
    aliasedName,
    false,
    check: () => const CustomExpression<bool>('confirmed IN (0, 1)'),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _resolutionReasonMeta = const VerificationMeta(
    'resolutionReason',
  );
  @override
  late final GeneratedColumn<String> resolutionReason = GeneratedColumn<String>(
    'resolution_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _resolvedByMeta = const VerificationMeta(
    'resolvedBy',
  );
  @override
  late final GeneratedColumn<String> resolvedBy = GeneratedColumn<String>(
    'resolved_by',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _resolvedAtMeta = const VerificationMeta(
    'resolvedAt',
  );
  @override
  late final GeneratedColumn<String> resolvedAt = GeneratedColumn<String>(
    'resolved_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    runId,
    issueCode,
    severity,
    locationJson,
    paramsJson,
    confirmed,
    resolutionReason,
    resolvedBy,
    resolvedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'run_issues';
  @override
  VerificationContext validateIntegrity(
    Insertable<RunIssueRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('run_id')) {
      context.handle(
        _runIdMeta,
        runId.isAcceptableOrUnknown(data['run_id']!, _runIdMeta),
      );
    } else if (isInserting) {
      context.missing(_runIdMeta);
    }
    if (data.containsKey('issue_code')) {
      context.handle(
        _issueCodeMeta,
        issueCode.isAcceptableOrUnknown(data['issue_code']!, _issueCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_issueCodeMeta);
    }
    if (data.containsKey('severity')) {
      context.handle(
        _severityMeta,
        severity.isAcceptableOrUnknown(data['severity']!, _severityMeta),
      );
    } else if (isInserting) {
      context.missing(_severityMeta);
    }
    if (data.containsKey('location_json')) {
      context.handle(
        _locationJsonMeta,
        locationJson.isAcceptableOrUnknown(
          data['location_json']!,
          _locationJsonMeta,
        ),
      );
    }
    if (data.containsKey('params_json')) {
      context.handle(
        _paramsJsonMeta,
        paramsJson.isAcceptableOrUnknown(data['params_json']!, _paramsJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_paramsJsonMeta);
    }
    if (data.containsKey('confirmed')) {
      context.handle(
        _confirmedMeta,
        confirmed.isAcceptableOrUnknown(data['confirmed']!, _confirmedMeta),
      );
    } else if (isInserting) {
      context.missing(_confirmedMeta);
    }
    if (data.containsKey('resolution_reason')) {
      context.handle(
        _resolutionReasonMeta,
        resolutionReason.isAcceptableOrUnknown(
          data['resolution_reason']!,
          _resolutionReasonMeta,
        ),
      );
    }
    if (data.containsKey('resolved_by')) {
      context.handle(
        _resolvedByMeta,
        resolvedBy.isAcceptableOrUnknown(data['resolved_by']!, _resolvedByMeta),
      );
    }
    if (data.containsKey('resolved_at')) {
      context.handle(
        _resolvedAtMeta,
        resolvedAt.isAcceptableOrUnknown(data['resolved_at']!, _resolvedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RunIssueRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RunIssueRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      runId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}run_id'],
      )!,
      issueCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}issue_code'],
      )!,
      severity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}severity'],
      )!,
      locationJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location_json'],
      ),
      paramsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}params_json'],
      )!,
      confirmed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}confirmed'],
      )!,
      resolutionReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}resolution_reason'],
      ),
      resolvedBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}resolved_by'],
      ),
      resolvedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}resolved_at'],
      ),
    );
  }

  @override
  $RunIssuesTable createAlias(String alias) {
    return $RunIssuesTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class RunIssueRecord extends DataClass implements Insertable<RunIssueRecord> {
  /// UUID primary key.
  final String id;

  /// Parent run ID.
  final String runId;

  /// Machine-readable issue code.
  final String issueCode;

  /// Severity: `blocking`, `needs_confirmation`, or `info`.
  final String severity;

  /// Optional JSON cell coordinates (`sheet`, `row`, `column`).
  final String? locationJson;

  /// JSON-encoded structured parameters (no prose).
  final String paramsJson;

  /// Confirmation flag (`0` unconfirmed, `1` confirmed).
  final int confirmed;

  /// Operator resolution reason (non-empty when confirmed).
  final String? resolutionReason;

  /// Actor ID who resolved/confirmed the issue.
  final String? resolvedBy;

  /// UTC ISO-8601 resolution timestamp.
  final String? resolvedAt;
  const RunIssueRecord({
    required this.id,
    required this.runId,
    required this.issueCode,
    required this.severity,
    this.locationJson,
    required this.paramsJson,
    required this.confirmed,
    this.resolutionReason,
    this.resolvedBy,
    this.resolvedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['run_id'] = Variable<String>(runId);
    map['issue_code'] = Variable<String>(issueCode);
    map['severity'] = Variable<String>(severity);
    if (!nullToAbsent || locationJson != null) {
      map['location_json'] = Variable<String>(locationJson);
    }
    map['params_json'] = Variable<String>(paramsJson);
    map['confirmed'] = Variable<int>(confirmed);
    if (!nullToAbsent || resolutionReason != null) {
      map['resolution_reason'] = Variable<String>(resolutionReason);
    }
    if (!nullToAbsent || resolvedBy != null) {
      map['resolved_by'] = Variable<String>(resolvedBy);
    }
    if (!nullToAbsent || resolvedAt != null) {
      map['resolved_at'] = Variable<String>(resolvedAt);
    }
    return map;
  }

  RunIssuesCompanion toCompanion(bool nullToAbsent) {
    return RunIssuesCompanion(
      id: Value(id),
      runId: Value(runId),
      issueCode: Value(issueCode),
      severity: Value(severity),
      locationJson: locationJson == null && nullToAbsent
          ? const Value.absent()
          : Value(locationJson),
      paramsJson: Value(paramsJson),
      confirmed: Value(confirmed),
      resolutionReason: resolutionReason == null && nullToAbsent
          ? const Value.absent()
          : Value(resolutionReason),
      resolvedBy: resolvedBy == null && nullToAbsent
          ? const Value.absent()
          : Value(resolvedBy),
      resolvedAt: resolvedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(resolvedAt),
    );
  }

  factory RunIssueRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RunIssueRecord(
      id: serializer.fromJson<String>(json['id']),
      runId: serializer.fromJson<String>(json['runId']),
      issueCode: serializer.fromJson<String>(json['issueCode']),
      severity: serializer.fromJson<String>(json['severity']),
      locationJson: serializer.fromJson<String?>(json['locationJson']),
      paramsJson: serializer.fromJson<String>(json['paramsJson']),
      confirmed: serializer.fromJson<int>(json['confirmed']),
      resolutionReason: serializer.fromJson<String?>(json['resolutionReason']),
      resolvedBy: serializer.fromJson<String?>(json['resolvedBy']),
      resolvedAt: serializer.fromJson<String?>(json['resolvedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'runId': serializer.toJson<String>(runId),
      'issueCode': serializer.toJson<String>(issueCode),
      'severity': serializer.toJson<String>(severity),
      'locationJson': serializer.toJson<String?>(locationJson),
      'paramsJson': serializer.toJson<String>(paramsJson),
      'confirmed': serializer.toJson<int>(confirmed),
      'resolutionReason': serializer.toJson<String?>(resolutionReason),
      'resolvedBy': serializer.toJson<String?>(resolvedBy),
      'resolvedAt': serializer.toJson<String?>(resolvedAt),
    };
  }

  RunIssueRecord copyWith({
    String? id,
    String? runId,
    String? issueCode,
    String? severity,
    Value<String?> locationJson = const Value.absent(),
    String? paramsJson,
    int? confirmed,
    Value<String?> resolutionReason = const Value.absent(),
    Value<String?> resolvedBy = const Value.absent(),
    Value<String?> resolvedAt = const Value.absent(),
  }) => RunIssueRecord(
    id: id ?? this.id,
    runId: runId ?? this.runId,
    issueCode: issueCode ?? this.issueCode,
    severity: severity ?? this.severity,
    locationJson: locationJson.present ? locationJson.value : this.locationJson,
    paramsJson: paramsJson ?? this.paramsJson,
    confirmed: confirmed ?? this.confirmed,
    resolutionReason: resolutionReason.present
        ? resolutionReason.value
        : this.resolutionReason,
    resolvedBy: resolvedBy.present ? resolvedBy.value : this.resolvedBy,
    resolvedAt: resolvedAt.present ? resolvedAt.value : this.resolvedAt,
  );
  RunIssueRecord copyWithCompanion(RunIssuesCompanion data) {
    return RunIssueRecord(
      id: data.id.present ? data.id.value : this.id,
      runId: data.runId.present ? data.runId.value : this.runId,
      issueCode: data.issueCode.present ? data.issueCode.value : this.issueCode,
      severity: data.severity.present ? data.severity.value : this.severity,
      locationJson: data.locationJson.present
          ? data.locationJson.value
          : this.locationJson,
      paramsJson: data.paramsJson.present
          ? data.paramsJson.value
          : this.paramsJson,
      confirmed: data.confirmed.present ? data.confirmed.value : this.confirmed,
      resolutionReason: data.resolutionReason.present
          ? data.resolutionReason.value
          : this.resolutionReason,
      resolvedBy: data.resolvedBy.present
          ? data.resolvedBy.value
          : this.resolvedBy,
      resolvedAt: data.resolvedAt.present
          ? data.resolvedAt.value
          : this.resolvedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RunIssueRecord(')
          ..write('id: $id, ')
          ..write('runId: $runId, ')
          ..write('issueCode: $issueCode, ')
          ..write('severity: $severity, ')
          ..write('locationJson: $locationJson, ')
          ..write('paramsJson: $paramsJson, ')
          ..write('confirmed: $confirmed, ')
          ..write('resolutionReason: $resolutionReason, ')
          ..write('resolvedBy: $resolvedBy, ')
          ..write('resolvedAt: $resolvedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    runId,
    issueCode,
    severity,
    locationJson,
    paramsJson,
    confirmed,
    resolutionReason,
    resolvedBy,
    resolvedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RunIssueRecord &&
          other.id == this.id &&
          other.runId == this.runId &&
          other.issueCode == this.issueCode &&
          other.severity == this.severity &&
          other.locationJson == this.locationJson &&
          other.paramsJson == this.paramsJson &&
          other.confirmed == this.confirmed &&
          other.resolutionReason == this.resolutionReason &&
          other.resolvedBy == this.resolvedBy &&
          other.resolvedAt == this.resolvedAt);
}

class RunIssuesCompanion extends UpdateCompanion<RunIssueRecord> {
  final Value<String> id;
  final Value<String> runId;
  final Value<String> issueCode;
  final Value<String> severity;
  final Value<String?> locationJson;
  final Value<String> paramsJson;
  final Value<int> confirmed;
  final Value<String?> resolutionReason;
  final Value<String?> resolvedBy;
  final Value<String?> resolvedAt;
  final Value<int> rowid;
  const RunIssuesCompanion({
    this.id = const Value.absent(),
    this.runId = const Value.absent(),
    this.issueCode = const Value.absent(),
    this.severity = const Value.absent(),
    this.locationJson = const Value.absent(),
    this.paramsJson = const Value.absent(),
    this.confirmed = const Value.absent(),
    this.resolutionReason = const Value.absent(),
    this.resolvedBy = const Value.absent(),
    this.resolvedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RunIssuesCompanion.insert({
    required String id,
    required String runId,
    required String issueCode,
    required String severity,
    this.locationJson = const Value.absent(),
    required String paramsJson,
    required int confirmed,
    this.resolutionReason = const Value.absent(),
    this.resolvedBy = const Value.absent(),
    this.resolvedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       runId = Value(runId),
       issueCode = Value(issueCode),
       severity = Value(severity),
       paramsJson = Value(paramsJson),
       confirmed = Value(confirmed);
  static Insertable<RunIssueRecord> custom({
    Expression<String>? id,
    Expression<String>? runId,
    Expression<String>? issueCode,
    Expression<String>? severity,
    Expression<String>? locationJson,
    Expression<String>? paramsJson,
    Expression<int>? confirmed,
    Expression<String>? resolutionReason,
    Expression<String>? resolvedBy,
    Expression<String>? resolvedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (runId != null) 'run_id': runId,
      if (issueCode != null) 'issue_code': issueCode,
      if (severity != null) 'severity': severity,
      if (locationJson != null) 'location_json': locationJson,
      if (paramsJson != null) 'params_json': paramsJson,
      if (confirmed != null) 'confirmed': confirmed,
      if (resolutionReason != null) 'resolution_reason': resolutionReason,
      if (resolvedBy != null) 'resolved_by': resolvedBy,
      if (resolvedAt != null) 'resolved_at': resolvedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RunIssuesCompanion copyWith({
    Value<String>? id,
    Value<String>? runId,
    Value<String>? issueCode,
    Value<String>? severity,
    Value<String?>? locationJson,
    Value<String>? paramsJson,
    Value<int>? confirmed,
    Value<String?>? resolutionReason,
    Value<String?>? resolvedBy,
    Value<String?>? resolvedAt,
    Value<int>? rowid,
  }) {
    return RunIssuesCompanion(
      id: id ?? this.id,
      runId: runId ?? this.runId,
      issueCode: issueCode ?? this.issueCode,
      severity: severity ?? this.severity,
      locationJson: locationJson ?? this.locationJson,
      paramsJson: paramsJson ?? this.paramsJson,
      confirmed: confirmed ?? this.confirmed,
      resolutionReason: resolutionReason ?? this.resolutionReason,
      resolvedBy: resolvedBy ?? this.resolvedBy,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (runId.present) {
      map['run_id'] = Variable<String>(runId.value);
    }
    if (issueCode.present) {
      map['issue_code'] = Variable<String>(issueCode.value);
    }
    if (severity.present) {
      map['severity'] = Variable<String>(severity.value);
    }
    if (locationJson.present) {
      map['location_json'] = Variable<String>(locationJson.value);
    }
    if (paramsJson.present) {
      map['params_json'] = Variable<String>(paramsJson.value);
    }
    if (confirmed.present) {
      map['confirmed'] = Variable<int>(confirmed.value);
    }
    if (resolutionReason.present) {
      map['resolution_reason'] = Variable<String>(resolutionReason.value);
    }
    if (resolvedBy.present) {
      map['resolved_by'] = Variable<String>(resolvedBy.value);
    }
    if (resolvedAt.present) {
      map['resolved_at'] = Variable<String>(resolvedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RunIssuesCompanion(')
          ..write('id: $id, ')
          ..write('runId: $runId, ')
          ..write('issueCode: $issueCode, ')
          ..write('severity: $severity, ')
          ..write('locationJson: $locationJson, ')
          ..write('paramsJson: $paramsJson, ')
          ..write('confirmed: $confirmed, ')
          ..write('resolutionReason: $resolutionReason, ')
          ..write('resolvedBy: $resolvedBy, ')
          ..write('resolvedAt: $resolvedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AuditLogTable extends AuditLog
    with TableInfo<$AuditLogTable, AuditLogRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AuditLogTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _seqMeta = const VerificationMeta('seq');
  @override
  late final GeneratedColumn<int> seq = GeneratedColumn<int>(
    'seq',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta(
    'occurredAt',
  );
  @override
  late final GeneratedColumn<String> occurredAt = GeneratedColumn<String>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actorIdMeta = const VerificationMeta(
    'actorId',
  );
  @override
  late final GeneratedColumn<String> actorId = GeneratedColumn<String>(
    'actor_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actorRoleMeta = const VerificationMeta(
    'actorRole',
  );
  @override
  late final GeneratedColumn<String> actorRole = GeneratedColumn<String>(
    'actor_role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actionCodeMeta = const VerificationMeta(
    'actionCode',
  );
  @override
  late final GeneratedColumn<String> actionCode = GeneratedColumn<String>(
    'action_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityTypeMeta = const VerificationMeta(
    'entityType',
  );
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
    'entity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _metadataJsonMeta = const VerificationMeta(
    'metadataJson',
  );
  @override
  late final GeneratedColumn<String> metadataJson = GeneratedColumn<String>(
    'metadata_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _prevHashMeta = const VerificationMeta(
    'prevHash',
  );
  @override
  late final GeneratedColumn<String> prevHash = GeneratedColumn<String>(
    'prev_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entryHashMeta = const VerificationMeta(
    'entryHash',
  );
  @override
  late final GeneratedColumn<String> entryHash = GeneratedColumn<String>(
    'entry_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    seq,
    id,
    occurredAt,
    actorId,
    actorRole,
    actionCode,
    entityType,
    entityId,
    metadataJson,
    prevHash,
    entryHash,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'audit_log';
  @override
  VerificationContext validateIntegrity(
    Insertable<AuditLogRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('seq')) {
      context.handle(
        _seqMeta,
        seq.isAcceptableOrUnknown(data['seq']!, _seqMeta),
      );
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('actor_id')) {
      context.handle(
        _actorIdMeta,
        actorId.isAcceptableOrUnknown(data['actor_id']!, _actorIdMeta),
      );
    } else if (isInserting) {
      context.missing(_actorIdMeta);
    }
    if (data.containsKey('actor_role')) {
      context.handle(
        _actorRoleMeta,
        actorRole.isAcceptableOrUnknown(data['actor_role']!, _actorRoleMeta),
      );
    } else if (isInserting) {
      context.missing(_actorRoleMeta);
    }
    if (data.containsKey('action_code')) {
      context.handle(
        _actionCodeMeta,
        actionCode.isAcceptableOrUnknown(data['action_code']!, _actionCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_actionCodeMeta);
    }
    if (data.containsKey('entity_type')) {
      context.handle(
        _entityTypeMeta,
        entityType.isAcceptableOrUnknown(data['entity_type']!, _entityTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('metadata_json')) {
      context.handle(
        _metadataJsonMeta,
        metadataJson.isAcceptableOrUnknown(
          data['metadata_json']!,
          _metadataJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_metadataJsonMeta);
    }
    if (data.containsKey('prev_hash')) {
      context.handle(
        _prevHashMeta,
        prevHash.isAcceptableOrUnknown(data['prev_hash']!, _prevHashMeta),
      );
    } else if (isInserting) {
      context.missing(_prevHashMeta);
    }
    if (data.containsKey('entry_hash')) {
      context.handle(
        _entryHashMeta,
        entryHash.isAcceptableOrUnknown(data['entry_hash']!, _entryHashMeta),
      );
    } else if (isInserting) {
      context.missing(_entryHashMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {seq};
  @override
  AuditLogRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AuditLogRow(
      seq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seq'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      occurredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}occurred_at'],
      )!,
      actorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}actor_id'],
      )!,
      actorRole: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}actor_role'],
      )!,
      actionCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action_code'],
      )!,
      entityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_type'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      )!,
      metadataJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}metadata_json'],
      )!,
      prevHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prev_hash'],
      )!,
      entryHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_hash'],
      )!,
    );
  }

  @override
  $AuditLogTable createAlias(String alias) {
    return $AuditLogTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class AuditLogRow extends DataClass implements Insertable<AuditLogRow> {
  /// Strictly monotonic sequence number.
  final int seq;

  /// Unique UUID event identifier.
  final String id;

  /// UTC ISO-8601 event timestamp.
  final String occurredAt;

  /// Actor identifier.
  final String actorId;

  /// Actor role.
  final String actorRole;

  /// Machine-readable action code.
  final String actionCode;

  /// Target entity type (`run`, `employee`, `settings`, etc.).
  final String entityType;

  /// Target entity ID.
  final String entityId;

  /// JSON-encoded codes/counts/IDs metadata (never names, amounts, or raw rows).
  final String metadataJson;

  /// SHA-256 hex digest of the previous entry (`'0' * 64` for genesis).
  final String prevHash;

  /// SHA-256 hex digest of `prev_hash|canonical_entry`.
  final String entryHash;
  const AuditLogRow({
    required this.seq,
    required this.id,
    required this.occurredAt,
    required this.actorId,
    required this.actorRole,
    required this.actionCode,
    required this.entityType,
    required this.entityId,
    required this.metadataJson,
    required this.prevHash,
    required this.entryHash,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['seq'] = Variable<int>(seq);
    map['id'] = Variable<String>(id);
    map['occurred_at'] = Variable<String>(occurredAt);
    map['actor_id'] = Variable<String>(actorId);
    map['actor_role'] = Variable<String>(actorRole);
    map['action_code'] = Variable<String>(actionCode);
    map['entity_type'] = Variable<String>(entityType);
    map['entity_id'] = Variable<String>(entityId);
    map['metadata_json'] = Variable<String>(metadataJson);
    map['prev_hash'] = Variable<String>(prevHash);
    map['entry_hash'] = Variable<String>(entryHash);
    return map;
  }

  AuditLogCompanion toCompanion(bool nullToAbsent) {
    return AuditLogCompanion(
      seq: Value(seq),
      id: Value(id),
      occurredAt: Value(occurredAt),
      actorId: Value(actorId),
      actorRole: Value(actorRole),
      actionCode: Value(actionCode),
      entityType: Value(entityType),
      entityId: Value(entityId),
      metadataJson: Value(metadataJson),
      prevHash: Value(prevHash),
      entryHash: Value(entryHash),
    );
  }

  factory AuditLogRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AuditLogRow(
      seq: serializer.fromJson<int>(json['seq']),
      id: serializer.fromJson<String>(json['id']),
      occurredAt: serializer.fromJson<String>(json['occurredAt']),
      actorId: serializer.fromJson<String>(json['actorId']),
      actorRole: serializer.fromJson<String>(json['actorRole']),
      actionCode: serializer.fromJson<String>(json['actionCode']),
      entityType: serializer.fromJson<String>(json['entityType']),
      entityId: serializer.fromJson<String>(json['entityId']),
      metadataJson: serializer.fromJson<String>(json['metadataJson']),
      prevHash: serializer.fromJson<String>(json['prevHash']),
      entryHash: serializer.fromJson<String>(json['entryHash']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'seq': serializer.toJson<int>(seq),
      'id': serializer.toJson<String>(id),
      'occurredAt': serializer.toJson<String>(occurredAt),
      'actorId': serializer.toJson<String>(actorId),
      'actorRole': serializer.toJson<String>(actorRole),
      'actionCode': serializer.toJson<String>(actionCode),
      'entityType': serializer.toJson<String>(entityType),
      'entityId': serializer.toJson<String>(entityId),
      'metadataJson': serializer.toJson<String>(metadataJson),
      'prevHash': serializer.toJson<String>(prevHash),
      'entryHash': serializer.toJson<String>(entryHash),
    };
  }

  AuditLogRow copyWith({
    int? seq,
    String? id,
    String? occurredAt,
    String? actorId,
    String? actorRole,
    String? actionCode,
    String? entityType,
    String? entityId,
    String? metadataJson,
    String? prevHash,
    String? entryHash,
  }) => AuditLogRow(
    seq: seq ?? this.seq,
    id: id ?? this.id,
    occurredAt: occurredAt ?? this.occurredAt,
    actorId: actorId ?? this.actorId,
    actorRole: actorRole ?? this.actorRole,
    actionCode: actionCode ?? this.actionCode,
    entityType: entityType ?? this.entityType,
    entityId: entityId ?? this.entityId,
    metadataJson: metadataJson ?? this.metadataJson,
    prevHash: prevHash ?? this.prevHash,
    entryHash: entryHash ?? this.entryHash,
  );
  AuditLogRow copyWithCompanion(AuditLogCompanion data) {
    return AuditLogRow(
      seq: data.seq.present ? data.seq.value : this.seq,
      id: data.id.present ? data.id.value : this.id,
      occurredAt: data.occurredAt.present
          ? data.occurredAt.value
          : this.occurredAt,
      actorId: data.actorId.present ? data.actorId.value : this.actorId,
      actorRole: data.actorRole.present ? data.actorRole.value : this.actorRole,
      actionCode: data.actionCode.present
          ? data.actionCode.value
          : this.actionCode,
      entityType: data.entityType.present
          ? data.entityType.value
          : this.entityType,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      metadataJson: data.metadataJson.present
          ? data.metadataJson.value
          : this.metadataJson,
      prevHash: data.prevHash.present ? data.prevHash.value : this.prevHash,
      entryHash: data.entryHash.present ? data.entryHash.value : this.entryHash,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AuditLogRow(')
          ..write('seq: $seq, ')
          ..write('id: $id, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('actorId: $actorId, ')
          ..write('actorRole: $actorRole, ')
          ..write('actionCode: $actionCode, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('metadataJson: $metadataJson, ')
          ..write('prevHash: $prevHash, ')
          ..write('entryHash: $entryHash')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    seq,
    id,
    occurredAt,
    actorId,
    actorRole,
    actionCode,
    entityType,
    entityId,
    metadataJson,
    prevHash,
    entryHash,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AuditLogRow &&
          other.seq == this.seq &&
          other.id == this.id &&
          other.occurredAt == this.occurredAt &&
          other.actorId == this.actorId &&
          other.actorRole == this.actorRole &&
          other.actionCode == this.actionCode &&
          other.entityType == this.entityType &&
          other.entityId == this.entityId &&
          other.metadataJson == this.metadataJson &&
          other.prevHash == this.prevHash &&
          other.entryHash == this.entryHash);
}

class AuditLogCompanion extends UpdateCompanion<AuditLogRow> {
  final Value<int> seq;
  final Value<String> id;
  final Value<String> occurredAt;
  final Value<String> actorId;
  final Value<String> actorRole;
  final Value<String> actionCode;
  final Value<String> entityType;
  final Value<String> entityId;
  final Value<String> metadataJson;
  final Value<String> prevHash;
  final Value<String> entryHash;
  const AuditLogCompanion({
    this.seq = const Value.absent(),
    this.id = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.actorId = const Value.absent(),
    this.actorRole = const Value.absent(),
    this.actionCode = const Value.absent(),
    this.entityType = const Value.absent(),
    this.entityId = const Value.absent(),
    this.metadataJson = const Value.absent(),
    this.prevHash = const Value.absent(),
    this.entryHash = const Value.absent(),
  });
  AuditLogCompanion.insert({
    this.seq = const Value.absent(),
    required String id,
    required String occurredAt,
    required String actorId,
    required String actorRole,
    required String actionCode,
    required String entityType,
    required String entityId,
    required String metadataJson,
    required String prevHash,
    required String entryHash,
  }) : id = Value(id),
       occurredAt = Value(occurredAt),
       actorId = Value(actorId),
       actorRole = Value(actorRole),
       actionCode = Value(actionCode),
       entityType = Value(entityType),
       entityId = Value(entityId),
       metadataJson = Value(metadataJson),
       prevHash = Value(prevHash),
       entryHash = Value(entryHash);
  static Insertable<AuditLogRow> custom({
    Expression<int>? seq,
    Expression<String>? id,
    Expression<String>? occurredAt,
    Expression<String>? actorId,
    Expression<String>? actorRole,
    Expression<String>? actionCode,
    Expression<String>? entityType,
    Expression<String>? entityId,
    Expression<String>? metadataJson,
    Expression<String>? prevHash,
    Expression<String>? entryHash,
  }) {
    return RawValuesInsertable({
      if (seq != null) 'seq': seq,
      if (id != null) 'id': id,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (actorId != null) 'actor_id': actorId,
      if (actorRole != null) 'actor_role': actorRole,
      if (actionCode != null) 'action_code': actionCode,
      if (entityType != null) 'entity_type': entityType,
      if (entityId != null) 'entity_id': entityId,
      if (metadataJson != null) 'metadata_json': metadataJson,
      if (prevHash != null) 'prev_hash': prevHash,
      if (entryHash != null) 'entry_hash': entryHash,
    });
  }

  AuditLogCompanion copyWith({
    Value<int>? seq,
    Value<String>? id,
    Value<String>? occurredAt,
    Value<String>? actorId,
    Value<String>? actorRole,
    Value<String>? actionCode,
    Value<String>? entityType,
    Value<String>? entityId,
    Value<String>? metadataJson,
    Value<String>? prevHash,
    Value<String>? entryHash,
  }) {
    return AuditLogCompanion(
      seq: seq ?? this.seq,
      id: id ?? this.id,
      occurredAt: occurredAt ?? this.occurredAt,
      actorId: actorId ?? this.actorId,
      actorRole: actorRole ?? this.actorRole,
      actionCode: actionCode ?? this.actionCode,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      metadataJson: metadataJson ?? this.metadataJson,
      prevHash: prevHash ?? this.prevHash,
      entryHash: entryHash ?? this.entryHash,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (seq.present) {
      map['seq'] = Variable<int>(seq.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<String>(occurredAt.value);
    }
    if (actorId.present) {
      map['actor_id'] = Variable<String>(actorId.value);
    }
    if (actorRole.present) {
      map['actor_role'] = Variable<String>(actorRole.value);
    }
    if (actionCode.present) {
      map['action_code'] = Variable<String>(actionCode.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (metadataJson.present) {
      map['metadata_json'] = Variable<String>(metadataJson.value);
    }
    if (prevHash.present) {
      map['prev_hash'] = Variable<String>(prevHash.value);
    }
    if (entryHash.present) {
      map['entry_hash'] = Variable<String>(entryHash.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AuditLogCompanion(')
          ..write('seq: $seq, ')
          ..write('id: $id, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('actorId: $actorId, ')
          ..write('actorRole: $actorRole, ')
          ..write('actionCode: $actionCode, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('metadataJson: $metadataJson, ')
          ..write('prevHash: $prevHash, ')
          ..write('entryHash: $entryHash')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings
    with TableInfo<$SettingsTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueJsonMeta = const VerificationMeta(
    'valueJson',
  );
  @override
  late final GeneratedColumn<String> valueJson = GeneratedColumn<String>(
    'value_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, valueJson, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value_json')) {
      context.handle(
        _valueJsonMeta,
        valueJson.isAcceptableOrUnknown(data['value_json']!, _valueJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_valueJsonMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      valueJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value_json'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  /// Setting key.
  final String key;

  /// JSON-encoded setting value.
  final String valueJson;

  /// UTC ISO-8601 last-update timestamp.
  final String updatedAt;
  const SettingRow({
    required this.key,
    required this.valueJson,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value_json'] = Variable<String>(valueJson);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(
      key: Value(key),
      valueJson: Value(valueJson),
      updatedAt: Value(updatedAt),
    );
  }

  factory SettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(
      key: serializer.fromJson<String>(json['key']),
      valueJson: serializer.fromJson<String>(json['valueJson']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'valueJson': serializer.toJson<String>(valueJson),
      'updatedAt': serializer.toJson<String>(updatedAt),
    };
  }

  SettingRow copyWith({String? key, String? valueJson, String? updatedAt}) =>
      SettingRow(
        key: key ?? this.key,
        valueJson: valueJson ?? this.valueJson,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  SettingRow copyWithCompanion(SettingsCompanion data) {
    return SettingRow(
      key: data.key.present ? data.key.value : this.key,
      valueJson: data.valueJson.present ? data.valueJson.value : this.valueJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
          ..write('key: $key, ')
          ..write('valueJson: $valueJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, valueJson, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingRow &&
          other.key == this.key &&
          other.valueJson == this.valueJson &&
          other.updatedAt == this.updatedAt);
}

class SettingsCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> key;
  final Value<String> valueJson;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const SettingsCompanion({
    this.key = const Value.absent(),
    this.valueJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsCompanion.insert({
    required String key,
    required String valueJson,
    required String updatedAt,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       valueJson = Value(valueJson),
       updatedAt = Value(updatedAt);
  static Insertable<SettingRow> custom({
    Expression<String>? key,
    Expression<String>? valueJson,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (valueJson != null) 'value_json': valueJson,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? valueJson,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return SettingsCompanion(
      key: key ?? this.key,
      valueJson: valueJson ?? this.valueJson,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (valueJson.present) {
      map['value_json'] = Variable<String>(valueJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsCompanion(')
          ..write('key: $key, ')
          ..write('valueJson: $valueJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $AppMetaTable appMeta = $AppMetaTable(this);
  late final $EmployeesTable employees = $EmployeesTable(this);
  late final $EmployeeAliasesTable employeeAliases = $EmployeeAliasesTable(
    this,
  );
  late final $ParserProfilesTable parserProfiles = $ParserProfilesTable(this);
  late final $RunsTable runs = $RunsTable(this);
  late final $RunRowsTable runRows = $RunRowsTable(this);
  late final $RunIssuesTable runIssues = $RunIssuesTable(this);
  late final $AuditLogTable auditLog = $AuditLogTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    appMeta,
    employees,
    employeeAliases,
    parserProfiles,
    runs,
    runRows,
    runIssues,
    auditLog,
    settings,
  ];
}

typedef $$AppMetaTableCreateCompanionBuilder =
    AppMetaCompanion Function({
      Value<int> id,
      required int schemaVersion,
      required String appVersion,
      required String createdAt,
      Value<int> auditTailSeq,
      Value<String> auditTailHash,
    });
typedef $$AppMetaTableUpdateCompanionBuilder =
    AppMetaCompanion Function({
      Value<int> id,
      Value<int> schemaVersion,
      Value<String> appVersion,
      Value<String> createdAt,
      Value<int> auditTailSeq,
      Value<String> auditTailHash,
    });

class $$AppMetaTableFilterComposer
    extends Composer<_$AppDatabase, $AppMetaTable> {
  $$AppMetaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get appVersion => $composableBuilder(
    column: $table.appVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get auditTailSeq => $composableBuilder(
    column: $table.auditTailSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get auditTailHash => $composableBuilder(
    column: $table.auditTailHash,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppMetaTableOrderingComposer
    extends Composer<_$AppDatabase, $AppMetaTable> {
  $$AppMetaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get appVersion => $composableBuilder(
    column: $table.appVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get auditTailSeq => $composableBuilder(
    column: $table.auditTailSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get auditTailHash => $composableBuilder(
    column: $table.auditTailHash,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppMetaTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppMetaTable> {
  $$AppMetaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get appVersion => $composableBuilder(
    column: $table.appVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get auditTailSeq => $composableBuilder(
    column: $table.auditTailSeq,
    builder: (column) => column,
  );

  GeneratedColumn<String> get auditTailHash => $composableBuilder(
    column: $table.auditTailHash,
    builder: (column) => column,
  );
}

class $$AppMetaTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppMetaTable,
          AppMetaRow,
          $$AppMetaTableFilterComposer,
          $$AppMetaTableOrderingComposer,
          $$AppMetaTableAnnotationComposer,
          $$AppMetaTableCreateCompanionBuilder,
          $$AppMetaTableUpdateCompanionBuilder,
          (
            AppMetaRow,
            BaseReferences<_$AppDatabase, $AppMetaTable, AppMetaRow>,
          ),
          AppMetaRow,
          PrefetchHooks Function()
        > {
  $$AppMetaTableTableManager(_$AppDatabase db, $AppMetaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppMetaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppMetaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppMetaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> schemaVersion = const Value.absent(),
                Value<String> appVersion = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<int> auditTailSeq = const Value.absent(),
                Value<String> auditTailHash = const Value.absent(),
              }) => AppMetaCompanion(
                id: id,
                schemaVersion: schemaVersion,
                appVersion: appVersion,
                createdAt: createdAt,
                auditTailSeq: auditTailSeq,
                auditTailHash: auditTailHash,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int schemaVersion,
                required String appVersion,
                required String createdAt,
                Value<int> auditTailSeq = const Value.absent(),
                Value<String> auditTailHash = const Value.absent(),
              }) => AppMetaCompanion.insert(
                id: id,
                schemaVersion: schemaVersion,
                appVersion: appVersion,
                createdAt: createdAt,
                auditTailSeq: auditTailSeq,
                auditTailHash: auditTailHash,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppMetaTable, AppMetaRow>(table),
                  BaseReferences<_$AppDatabase, $AppMetaTable, AppMetaRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppMetaTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppMetaTable,
      AppMetaRow,
      $$AppMetaTableFilterComposer,
      $$AppMetaTableOrderingComposer,
      $$AppMetaTableAnnotationComposer,
      $$AppMetaTableCreateCompanionBuilder,
      $$AppMetaTableUpdateCompanionBuilder,
      (AppMetaRow, BaseReferences<_$AppDatabase, $AppMetaTable, AppMetaRow>),
      AppMetaRow,
      PrefetchHooks Function()
    >;
typedef $$EmployeesTableCreateCompanionBuilder =
    EmployeesCompanion Function({
      required String id,
      required String fullName,
      required String nameKey,
      Value<String?> externalId,
      required int isActive,
      required String createdAt,
      required String updatedAt,
      Value<int> rowid,
    });
typedef $$EmployeesTableUpdateCompanionBuilder =
    EmployeesCompanion Function({
      Value<String> id,
      Value<String> fullName,
      Value<String> nameKey,
      Value<String?> externalId,
      Value<int> isActive,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<int> rowid,
    });

final class $$EmployeesTableReferences
    extends BaseReferences<_$AppDatabase, $EmployeesTable, EmployeeRow> {
  $$EmployeesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$EmployeeAliasesTable, List<EmployeeAliasRow>>
  _employeeAliasesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.employeeAliases,
    aliasName: 'employees__id__employee_aliases__employee_id',
  );

  $$EmployeeAliasesTableProcessedTableManager get employeeAliasesRefs {
    final manager = $$EmployeeAliasesTableTableManager(
      $_db,
      $_db.employeeAliases,
    ).filter((f) => f.employeeId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _employeeAliasesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$RunRowsTable, List<RunRowRecord>>
  _runRowsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.runRows,
    aliasName: 'employees__id__run_rows__employee_id',
  );

  $$RunRowsTableProcessedTableManager get runRowsRefs {
    final manager = $$RunRowsTableTableManager(
      $_db,
      $_db.runRows,
    ).filter((f) => f.employeeId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_runRowsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$EmployeesTableFilterComposer
    extends Composer<_$AppDatabase, $EmployeesTable> {
  $$EmployeesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fullName => $composableBuilder(
    column: $table.fullName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameKey => $composableBuilder(
    column: $table.nameKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> employeeAliasesRefs(
    Expression<bool> Function($$EmployeeAliasesTableFilterComposer f) f,
  ) {
    final $$EmployeeAliasesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.employeeAliases,
      getReferencedColumn: (t) => t.employeeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EmployeeAliasesTableFilterComposer(
            $db: $db,
            $table: $db.employeeAliases,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> runRowsRefs(
    Expression<bool> Function($$RunRowsTableFilterComposer f) f,
  ) {
    final $$RunRowsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.runRows,
      getReferencedColumn: (t) => t.employeeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RunRowsTableFilterComposer(
            $db: $db,
            $table: $db.runRows,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$EmployeesTableOrderingComposer
    extends Composer<_$AppDatabase, $EmployeesTable> {
  $$EmployeesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fullName => $composableBuilder(
    column: $table.fullName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameKey => $composableBuilder(
    column: $table.nameKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EmployeesTableAnnotationComposer
    extends Composer<_$AppDatabase, $EmployeesTable> {
  $$EmployeesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get fullName =>
      $composableBuilder(column: $table.fullName, builder: (column) => column);

  GeneratedColumn<String> get nameKey =>
      $composableBuilder(column: $table.nameKey, builder: (column) => column);

  GeneratedColumn<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> employeeAliasesRefs<T extends Object>(
    Expression<T> Function($$EmployeeAliasesTableAnnotationComposer a) f,
  ) {
    final $$EmployeeAliasesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.employeeAliases,
      getReferencedColumn: (t) => t.employeeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EmployeeAliasesTableAnnotationComposer(
            $db: $db,
            $table: $db.employeeAliases,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> runRowsRefs<T extends Object>(
    Expression<T> Function($$RunRowsTableAnnotationComposer a) f,
  ) {
    final $$RunRowsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.runRows,
      getReferencedColumn: (t) => t.employeeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RunRowsTableAnnotationComposer(
            $db: $db,
            $table: $db.runRows,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$EmployeesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EmployeesTable,
          EmployeeRow,
          $$EmployeesTableFilterComposer,
          $$EmployeesTableOrderingComposer,
          $$EmployeesTableAnnotationComposer,
          $$EmployeesTableCreateCompanionBuilder,
          $$EmployeesTableUpdateCompanionBuilder,
          (EmployeeRow, $$EmployeesTableReferences),
          EmployeeRow,
          PrefetchHooks Function({bool employeeAliasesRefs, bool runRowsRefs})
        > {
  $$EmployeesTableTableManager(_$AppDatabase db, $EmployeesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EmployeesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EmployeesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EmployeesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> fullName = const Value.absent(),
                Value<String> nameKey = const Value.absent(),
                Value<String?> externalId = const Value.absent(),
                Value<int> isActive = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EmployeesCompanion(
                id: id,
                fullName: fullName,
                nameKey: nameKey,
                externalId: externalId,
                isActive: isActive,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String fullName,
                required String nameKey,
                Value<String?> externalId = const Value.absent(),
                required int isActive,
                required String createdAt,
                required String updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => EmployeesCompanion.insert(
                id: id,
                fullName: fullName,
                nameKey: nameKey,
                externalId: externalId,
                isActive: isActive,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EmployeesTable, EmployeeRow>(table),
                  $$EmployeesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({employeeAliasesRefs = false, runRowsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (employeeAliasesRefs) db.employeeAliases,
                    if (runRowsRefs) db.runRows,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (employeeAliasesRefs)
                        await $_getPrefetchedDataByColumns<
                          EmployeeRow,
                          $EmployeesTable,
                          EmployeeAliasRow,
                          $EmployeeAliasesTable
                        >(
                          currentTable: table,
                          referencedTable: $$EmployeesTableReferences
                              ._employeeAliasesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$EmployeesTableReferences(
                                db,
                                table,
                                p0,
                              ).employeeAliasesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'employee_id',
                          typedResults: items,
                        ),
                      if (runRowsRefs)
                        await $_getPrefetchedDataByColumns<
                          EmployeeRow,
                          $EmployeesTable,
                          RunRowRecord,
                          $RunRowsTable
                        >(
                          currentTable: table,
                          referencedTable: $$EmployeesTableReferences
                              ._runRowsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$EmployeesTableReferences(
                                db,
                                table,
                                p0,
                              ).runRowsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'employee_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$EmployeesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EmployeesTable,
      EmployeeRow,
      $$EmployeesTableFilterComposer,
      $$EmployeesTableOrderingComposer,
      $$EmployeesTableAnnotationComposer,
      $$EmployeesTableCreateCompanionBuilder,
      $$EmployeesTableUpdateCompanionBuilder,
      (EmployeeRow, $$EmployeesTableReferences),
      EmployeeRow,
      PrefetchHooks Function({bool employeeAliasesRefs, bool runRowsRefs})
    >;
typedef $$EmployeeAliasesTableCreateCompanionBuilder =
    EmployeeAliasesCompanion Function({
      required String id,
      required String employeeId,
      required String aliasName,
      required String aliasKey,
      required String createdAt,
      Value<int> rowid,
    });
typedef $$EmployeeAliasesTableUpdateCompanionBuilder =
    EmployeeAliasesCompanion Function({
      Value<String> id,
      Value<String> employeeId,
      Value<String> aliasName,
      Value<String> aliasKey,
      Value<String> createdAt,
      Value<int> rowid,
    });

final class $$EmployeeAliasesTableReferences
    extends
        BaseReferences<_$AppDatabase, $EmployeeAliasesTable, EmployeeAliasRow> {
  $$EmployeeAliasesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $EmployeesTable _employeeIdTable(_$AppDatabase db) =>
      db.employees.createAlias('employee_aliases__employee_id__employees__id');

  $$EmployeesTableProcessedTableManager get employeeId {
    final $_column = $_itemColumn<String>('employee_id')!;

    final manager = $$EmployeesTableTableManager(
      $_db,
      $_db.employees,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_employeeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$EmployeeAliasesTableFilterComposer
    extends Composer<_$AppDatabase, $EmployeeAliasesTable> {
  $$EmployeeAliasesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get aliasName => $composableBuilder(
    column: $table.aliasName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get aliasKey => $composableBuilder(
    column: $table.aliasKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$EmployeesTableFilterComposer get employeeId {
    final $$EmployeesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.employeeId,
      referencedTable: $db.employees,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EmployeesTableFilterComposer(
            $db: $db,
            $table: $db.employees,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EmployeeAliasesTableOrderingComposer
    extends Composer<_$AppDatabase, $EmployeeAliasesTable> {
  $$EmployeeAliasesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get aliasName => $composableBuilder(
    column: $table.aliasName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get aliasKey => $composableBuilder(
    column: $table.aliasKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$EmployeesTableOrderingComposer get employeeId {
    final $$EmployeesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.employeeId,
      referencedTable: $db.employees,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EmployeesTableOrderingComposer(
            $db: $db,
            $table: $db.employees,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EmployeeAliasesTableAnnotationComposer
    extends Composer<_$AppDatabase, $EmployeeAliasesTable> {
  $$EmployeeAliasesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get aliasName =>
      $composableBuilder(column: $table.aliasName, builder: (column) => column);

  GeneratedColumn<String> get aliasKey =>
      $composableBuilder(column: $table.aliasKey, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$EmployeesTableAnnotationComposer get employeeId {
    final $$EmployeesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.employeeId,
      referencedTable: $db.employees,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EmployeesTableAnnotationComposer(
            $db: $db,
            $table: $db.employees,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EmployeeAliasesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EmployeeAliasesTable,
          EmployeeAliasRow,
          $$EmployeeAliasesTableFilterComposer,
          $$EmployeeAliasesTableOrderingComposer,
          $$EmployeeAliasesTableAnnotationComposer,
          $$EmployeeAliasesTableCreateCompanionBuilder,
          $$EmployeeAliasesTableUpdateCompanionBuilder,
          (EmployeeAliasRow, $$EmployeeAliasesTableReferences),
          EmployeeAliasRow,
          PrefetchHooks Function({bool employeeId})
        > {
  $$EmployeeAliasesTableTableManager(
    _$AppDatabase db,
    $EmployeeAliasesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EmployeeAliasesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EmployeeAliasesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EmployeeAliasesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> employeeId = const Value.absent(),
                Value<String> aliasName = const Value.absent(),
                Value<String> aliasKey = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EmployeeAliasesCompanion(
                id: id,
                employeeId: employeeId,
                aliasName: aliasName,
                aliasKey: aliasKey,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String employeeId,
                required String aliasName,
                required String aliasKey,
                required String createdAt,
                Value<int> rowid = const Value.absent(),
              }) => EmployeeAliasesCompanion.insert(
                id: id,
                employeeId: employeeId,
                aliasName: aliasName,
                aliasKey: aliasKey,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EmployeeAliasesTable, EmployeeAliasRow>(table),
                  $$EmployeeAliasesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({employeeId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (employeeId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.employeeId,
                                referencedTable:
                                    $$EmployeeAliasesTableReferences
                                        ._employeeIdTable(db),
                                referencedColumn:
                                    $$EmployeeAliasesTableReferences
                                        ._employeeIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$EmployeeAliasesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EmployeeAliasesTable,
      EmployeeAliasRow,
      $$EmployeeAliasesTableFilterComposer,
      $$EmployeeAliasesTableOrderingComposer,
      $$EmployeeAliasesTableAnnotationComposer,
      $$EmployeeAliasesTableCreateCompanionBuilder,
      $$EmployeeAliasesTableUpdateCompanionBuilder,
      (EmployeeAliasRow, $$EmployeeAliasesTableReferences),
      EmployeeAliasRow,
      PrefetchHooks Function({bool employeeId})
    >;
typedef $$ParserProfilesTableCreateCompanionBuilder =
    ParserProfilesCompanion Function({
      required String id,
      required int versionNo,
      required String name,
      required String configJson,
      required int isActive,
      required String createdAt,
      Value<int> rowid,
    });
typedef $$ParserProfilesTableUpdateCompanionBuilder =
    ParserProfilesCompanion Function({
      Value<String> id,
      Value<int> versionNo,
      Value<String> name,
      Value<String> configJson,
      Value<int> isActive,
      Value<String> createdAt,
      Value<int> rowid,
    });

final class $$ParserProfilesTableReferences
    extends
        BaseReferences<_$AppDatabase, $ParserProfilesTable, ParserProfileRow> {
  $$ParserProfilesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$RunsTable, List<RunRecord>> _runsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.runs,
    aliasName: 'parser_profiles__id__runs__parser_profile_id',
  );

  $$RunsTableProcessedTableManager get runsRefs {
    final manager = $$RunsTableTableManager($_db, $_db.runs).filter(
      (f) => f.parserProfileId.id.sqlEquals($_itemColumn<String>('id')!),
    );

    final cache = $_typedResult.readTableOrNull(_runsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ParserProfilesTableFilterComposer
    extends Composer<_$AppDatabase, $ParserProfilesTable> {
  $$ParserProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get versionNo => $composableBuilder(
    column: $table.versionNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get configJson => $composableBuilder(
    column: $table.configJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> runsRefs(
    Expression<bool> Function($$RunsTableFilterComposer f) f,
  ) {
    final $$RunsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.runs,
      getReferencedColumn: (t) => t.parserProfileId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RunsTableFilterComposer(
            $db: $db,
            $table: $db.runs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ParserProfilesTableOrderingComposer
    extends Composer<_$AppDatabase, $ParserProfilesTable> {
  $$ParserProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get versionNo => $composableBuilder(
    column: $table.versionNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get configJson => $composableBuilder(
    column: $table.configJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ParserProfilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ParserProfilesTable> {
  $$ParserProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get versionNo =>
      $composableBuilder(column: $table.versionNo, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get configJson => $composableBuilder(
    column: $table.configJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> runsRefs<T extends Object>(
    Expression<T> Function($$RunsTableAnnotationComposer a) f,
  ) {
    final $$RunsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.runs,
      getReferencedColumn: (t) => t.parserProfileId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RunsTableAnnotationComposer(
            $db: $db,
            $table: $db.runs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ParserProfilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ParserProfilesTable,
          ParserProfileRow,
          $$ParserProfilesTableFilterComposer,
          $$ParserProfilesTableOrderingComposer,
          $$ParserProfilesTableAnnotationComposer,
          $$ParserProfilesTableCreateCompanionBuilder,
          $$ParserProfilesTableUpdateCompanionBuilder,
          (ParserProfileRow, $$ParserProfilesTableReferences),
          ParserProfileRow,
          PrefetchHooks Function({bool runsRefs})
        > {
  $$ParserProfilesTableTableManager(
    _$AppDatabase db,
    $ParserProfilesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ParserProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ParserProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ParserProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> versionNo = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> configJson = const Value.absent(),
                Value<int> isActive = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ParserProfilesCompanion(
                id: id,
                versionNo: versionNo,
                name: name,
                configJson: configJson,
                isActive: isActive,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required int versionNo,
                required String name,
                required String configJson,
                required int isActive,
                required String createdAt,
                Value<int> rowid = const Value.absent(),
              }) => ParserProfilesCompanion.insert(
                id: id,
                versionNo: versionNo,
                name: name,
                configJson: configJson,
                isActive: isActive,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ParserProfilesTable, ParserProfileRow>(table),
                  $$ParserProfilesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({runsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (runsRefs) db.runs],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (runsRefs)
                    await $_getPrefetchedDataByColumns<
                      ParserProfileRow,
                      $ParserProfilesTable,
                      RunRecord,
                      $RunsTable
                    >(
                      currentTable: table,
                      referencedTable: $$ParserProfilesTableReferences
                          ._runsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ParserProfilesTableReferences(
                            db,
                            table,
                            p0,
                          ).runsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'parser_profile_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ParserProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ParserProfilesTable,
      ParserProfileRow,
      $$ParserProfilesTableFilterComposer,
      $$ParserProfilesTableOrderingComposer,
      $$ParserProfilesTableAnnotationComposer,
      $$ParserProfilesTableCreateCompanionBuilder,
      $$ParserProfilesTableUpdateCompanionBuilder,
      (ParserProfileRow, $$ParserProfilesTableReferences),
      ParserProfileRow,
      PrefetchHooks Function({bool runsRefs})
    >;
typedef $$RunsTableCreateCompanionBuilder =
    RunsCompanion Function({
      required String id,
      required String runDate,
      required int versionNo,
      required String status,
      required String sourceSha256,
      Value<String?> outputSha256,
      Value<String?> outputPath,
      Value<String?> archiveSourcePath,
      Value<String?> archiveOutputPath,
      required String parserProfileId,
      required int grandTotalMinor,
      required int rowsRead,
      required int rowsApproved,
      Value<String?> correctionReason,
      Value<String?> supersedesRunId,
      required String createdAt,
      Value<String?> finalizedAt,
      Value<int> rowid,
    });
typedef $$RunsTableUpdateCompanionBuilder =
    RunsCompanion Function({
      Value<String> id,
      Value<String> runDate,
      Value<int> versionNo,
      Value<String> status,
      Value<String> sourceSha256,
      Value<String?> outputSha256,
      Value<String?> outputPath,
      Value<String?> archiveSourcePath,
      Value<String?> archiveOutputPath,
      Value<String> parserProfileId,
      Value<int> grandTotalMinor,
      Value<int> rowsRead,
      Value<int> rowsApproved,
      Value<String?> correctionReason,
      Value<String?> supersedesRunId,
      Value<String> createdAt,
      Value<String?> finalizedAt,
      Value<int> rowid,
    });

final class $$RunsTableReferences
    extends BaseReferences<_$AppDatabase, $RunsTable, RunRecord> {
  $$RunsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ParserProfilesTable _parserProfileIdTable(_$AppDatabase db) => db
      .parserProfiles
      .createAlias('runs__parser_profile_id__parser_profiles__id');

  $$ParserProfilesTableProcessedTableManager get parserProfileId {
    final $_column = $_itemColumn<String>('parser_profile_id')!;

    final manager = $$ParserProfilesTableTableManager(
      $_db,
      $_db.parserProfiles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_parserProfileIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $RunsTable _supersedesRunIdTable(_$AppDatabase db) =>
      db.runs.createAlias('runs__supersedes_run_id__runs__id');

  $$RunsTableProcessedTableManager? get supersedesRunId {
    final $_column = $_itemColumn<String>('supersedes_run_id');
    if ($_column == null) return null;
    final manager = $$RunsTableTableManager(
      $_db,
      $_db.runs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_supersedesRunIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$RunRowsTable, List<RunRowRecord>>
  _runRowsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.runRows,
    aliasName: 'runs__id__run_rows__run_id',
  );

  $$RunRowsTableProcessedTableManager get runRowsRefs {
    final manager = $$RunRowsTableTableManager(
      $_db,
      $_db.runRows,
    ).filter((f) => f.runId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_runRowsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$RunIssuesTable, List<RunIssueRecord>>
  _runIssuesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.runIssues,
    aliasName: 'runs__id__run_issues__run_id',
  );

  $$RunIssuesTableProcessedTableManager get runIssuesRefs {
    final manager = $$RunIssuesTableTableManager(
      $_db,
      $_db.runIssues,
    ).filter((f) => f.runId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_runIssuesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$RunsTableFilterComposer extends Composer<_$AppDatabase, $RunsTable> {
  $$RunsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get runDate => $composableBuilder(
    column: $table.runDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get versionNo => $composableBuilder(
    column: $table.versionNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceSha256 => $composableBuilder(
    column: $table.sourceSha256,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get outputSha256 => $composableBuilder(
    column: $table.outputSha256,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get outputPath => $composableBuilder(
    column: $table.outputPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get archiveSourcePath => $composableBuilder(
    column: $table.archiveSourcePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get archiveOutputPath => $composableBuilder(
    column: $table.archiveOutputPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get grandTotalMinor => $composableBuilder(
    column: $table.grandTotalMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rowsRead => $composableBuilder(
    column: $table.rowsRead,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rowsApproved => $composableBuilder(
    column: $table.rowsApproved,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get correctionReason => $composableBuilder(
    column: $table.correctionReason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get finalizedAt => $composableBuilder(
    column: $table.finalizedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ParserProfilesTableFilterComposer get parserProfileId {
    final $$ParserProfilesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parserProfileId,
      referencedTable: $db.parserProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ParserProfilesTableFilterComposer(
            $db: $db,
            $table: $db.parserProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$RunsTableFilterComposer get supersedesRunId {
    final $$RunsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.supersedesRunId,
      referencedTable: $db.runs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RunsTableFilterComposer(
            $db: $db,
            $table: $db.runs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> runRowsRefs(
    Expression<bool> Function($$RunRowsTableFilterComposer f) f,
  ) {
    final $$RunRowsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.runRows,
      getReferencedColumn: (t) => t.runId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RunRowsTableFilterComposer(
            $db: $db,
            $table: $db.runRows,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> runIssuesRefs(
    Expression<bool> Function($$RunIssuesTableFilterComposer f) f,
  ) {
    final $$RunIssuesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.runIssues,
      getReferencedColumn: (t) => t.runId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RunIssuesTableFilterComposer(
            $db: $db,
            $table: $db.runIssues,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$RunsTableOrderingComposer extends Composer<_$AppDatabase, $RunsTable> {
  $$RunsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get runDate => $composableBuilder(
    column: $table.runDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get versionNo => $composableBuilder(
    column: $table.versionNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceSha256 => $composableBuilder(
    column: $table.sourceSha256,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outputSha256 => $composableBuilder(
    column: $table.outputSha256,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outputPath => $composableBuilder(
    column: $table.outputPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get archiveSourcePath => $composableBuilder(
    column: $table.archiveSourcePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get archiveOutputPath => $composableBuilder(
    column: $table.archiveOutputPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get grandTotalMinor => $composableBuilder(
    column: $table.grandTotalMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rowsRead => $composableBuilder(
    column: $table.rowsRead,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rowsApproved => $composableBuilder(
    column: $table.rowsApproved,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get correctionReason => $composableBuilder(
    column: $table.correctionReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get finalizedAt => $composableBuilder(
    column: $table.finalizedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ParserProfilesTableOrderingComposer get parserProfileId {
    final $$ParserProfilesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parserProfileId,
      referencedTable: $db.parserProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ParserProfilesTableOrderingComposer(
            $db: $db,
            $table: $db.parserProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$RunsTableOrderingComposer get supersedesRunId {
    final $$RunsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.supersedesRunId,
      referencedTable: $db.runs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RunsTableOrderingComposer(
            $db: $db,
            $table: $db.runs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RunsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RunsTable> {
  $$RunsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get runDate =>
      $composableBuilder(column: $table.runDate, builder: (column) => column);

  GeneratedColumn<int> get versionNo =>
      $composableBuilder(column: $table.versionNo, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get sourceSha256 => $composableBuilder(
    column: $table.sourceSha256,
    builder: (column) => column,
  );

  GeneratedColumn<String> get outputSha256 => $composableBuilder(
    column: $table.outputSha256,
    builder: (column) => column,
  );

  GeneratedColumn<String> get outputPath => $composableBuilder(
    column: $table.outputPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get archiveSourcePath => $composableBuilder(
    column: $table.archiveSourcePath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get archiveOutputPath => $composableBuilder(
    column: $table.archiveOutputPath,
    builder: (column) => column,
  );

  GeneratedColumn<int> get grandTotalMinor => $composableBuilder(
    column: $table.grandTotalMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get rowsRead =>
      $composableBuilder(column: $table.rowsRead, builder: (column) => column);

  GeneratedColumn<int> get rowsApproved => $composableBuilder(
    column: $table.rowsApproved,
    builder: (column) => column,
  );

  GeneratedColumn<String> get correctionReason => $composableBuilder(
    column: $table.correctionReason,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get finalizedAt => $composableBuilder(
    column: $table.finalizedAt,
    builder: (column) => column,
  );

  $$ParserProfilesTableAnnotationComposer get parserProfileId {
    final $$ParserProfilesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parserProfileId,
      referencedTable: $db.parserProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ParserProfilesTableAnnotationComposer(
            $db: $db,
            $table: $db.parserProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$RunsTableAnnotationComposer get supersedesRunId {
    final $$RunsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.supersedesRunId,
      referencedTable: $db.runs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RunsTableAnnotationComposer(
            $db: $db,
            $table: $db.runs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> runRowsRefs<T extends Object>(
    Expression<T> Function($$RunRowsTableAnnotationComposer a) f,
  ) {
    final $$RunRowsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.runRows,
      getReferencedColumn: (t) => t.runId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RunRowsTableAnnotationComposer(
            $db: $db,
            $table: $db.runRows,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> runIssuesRefs<T extends Object>(
    Expression<T> Function($$RunIssuesTableAnnotationComposer a) f,
  ) {
    final $$RunIssuesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.runIssues,
      getReferencedColumn: (t) => t.runId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RunIssuesTableAnnotationComposer(
            $db: $db,
            $table: $db.runIssues,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$RunsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RunsTable,
          RunRecord,
          $$RunsTableFilterComposer,
          $$RunsTableOrderingComposer,
          $$RunsTableAnnotationComposer,
          $$RunsTableCreateCompanionBuilder,
          $$RunsTableUpdateCompanionBuilder,
          (RunRecord, $$RunsTableReferences),
          RunRecord,
          PrefetchHooks Function({
            bool parserProfileId,
            bool supersedesRunId,
            bool runRowsRefs,
            bool runIssuesRefs,
          })
        > {
  $$RunsTableTableManager(_$AppDatabase db, $RunsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RunsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RunsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RunsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> runDate = const Value.absent(),
                Value<int> versionNo = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> sourceSha256 = const Value.absent(),
                Value<String?> outputSha256 = const Value.absent(),
                Value<String?> outputPath = const Value.absent(),
                Value<String?> archiveSourcePath = const Value.absent(),
                Value<String?> archiveOutputPath = const Value.absent(),
                Value<String> parserProfileId = const Value.absent(),
                Value<int> grandTotalMinor = const Value.absent(),
                Value<int> rowsRead = const Value.absent(),
                Value<int> rowsApproved = const Value.absent(),
                Value<String?> correctionReason = const Value.absent(),
                Value<String?> supersedesRunId = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String?> finalizedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RunsCompanion(
                id: id,
                runDate: runDate,
                versionNo: versionNo,
                status: status,
                sourceSha256: sourceSha256,
                outputSha256: outputSha256,
                outputPath: outputPath,
                archiveSourcePath: archiveSourcePath,
                archiveOutputPath: archiveOutputPath,
                parserProfileId: parserProfileId,
                grandTotalMinor: grandTotalMinor,
                rowsRead: rowsRead,
                rowsApproved: rowsApproved,
                correctionReason: correctionReason,
                supersedesRunId: supersedesRunId,
                createdAt: createdAt,
                finalizedAt: finalizedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String runDate,
                required int versionNo,
                required String status,
                required String sourceSha256,
                Value<String?> outputSha256 = const Value.absent(),
                Value<String?> outputPath = const Value.absent(),
                Value<String?> archiveSourcePath = const Value.absent(),
                Value<String?> archiveOutputPath = const Value.absent(),
                required String parserProfileId,
                required int grandTotalMinor,
                required int rowsRead,
                required int rowsApproved,
                Value<String?> correctionReason = const Value.absent(),
                Value<String?> supersedesRunId = const Value.absent(),
                required String createdAt,
                Value<String?> finalizedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RunsCompanion.insert(
                id: id,
                runDate: runDate,
                versionNo: versionNo,
                status: status,
                sourceSha256: sourceSha256,
                outputSha256: outputSha256,
                outputPath: outputPath,
                archiveSourcePath: archiveSourcePath,
                archiveOutputPath: archiveOutputPath,
                parserProfileId: parserProfileId,
                grandTotalMinor: grandTotalMinor,
                rowsRead: rowsRead,
                rowsApproved: rowsApproved,
                correctionReason: correctionReason,
                supersedesRunId: supersedesRunId,
                createdAt: createdAt,
                finalizedAt: finalizedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RunsTable, RunRecord>(table),
                  $$RunsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                parserProfileId = false,
                supersedesRunId = false,
                runRowsRefs = false,
                runIssuesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (runRowsRefs) db.runRows,
                    if (runIssuesRefs) db.runIssues,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (parserProfileId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.parserProfileId,
                                    referencedTable: $$RunsTableReferences
                                        ._parserProfileIdTable(db),
                                    referencedColumn: $$RunsTableReferences
                                        ._parserProfileIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }
                        if (supersedesRunId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.supersedesRunId,
                                    referencedTable: $$RunsTableReferences
                                        ._supersedesRunIdTable(db),
                                    referencedColumn: $$RunsTableReferences
                                        ._supersedesRunIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (runRowsRefs)
                        await $_getPrefetchedDataByColumns<
                          RunRecord,
                          $RunsTable,
                          RunRowRecord,
                          $RunRowsTable
                        >(
                          currentTable: table,
                          referencedTable: $$RunsTableReferences
                              ._runRowsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$RunsTableReferences(db, table, p0).runRowsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'run_id',
                          typedResults: items,
                        ),
                      if (runIssuesRefs)
                        await $_getPrefetchedDataByColumns<
                          RunRecord,
                          $RunsTable,
                          RunIssueRecord,
                          $RunIssuesTable
                        >(
                          currentTable: table,
                          referencedTable: $$RunsTableReferences
                              ._runIssuesRefsTable(db),
                          managerFromTypedResult: (p0) => $$RunsTableReferences(
                            db,
                            table,
                            p0,
                          ).runIssuesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'run_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$RunsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RunsTable,
      RunRecord,
      $$RunsTableFilterComposer,
      $$RunsTableOrderingComposer,
      $$RunsTableAnnotationComposer,
      $$RunsTableCreateCompanionBuilder,
      $$RunsTableUpdateCompanionBuilder,
      (RunRecord, $$RunsTableReferences),
      RunRecord,
      PrefetchHooks Function({
        bool parserProfileId,
        bool supersedesRunId,
        bool runRowsRefs,
        bool runIssuesRefs,
      })
    >;
typedef $$RunRowsTableCreateCompanionBuilder =
    RunRowsCompanion Function({
      required String id,
      required String runId,
      required String employeeId,
      required String employeeNameSnapshot,
      required int rank,
      required int totalMinor,
      required int approvedRowCount,
      required int isActiveSnapshot,
      Value<int> rowid,
    });
typedef $$RunRowsTableUpdateCompanionBuilder =
    RunRowsCompanion Function({
      Value<String> id,
      Value<String> runId,
      Value<String> employeeId,
      Value<String> employeeNameSnapshot,
      Value<int> rank,
      Value<int> totalMinor,
      Value<int> approvedRowCount,
      Value<int> isActiveSnapshot,
      Value<int> rowid,
    });

final class $$RunRowsTableReferences
    extends BaseReferences<_$AppDatabase, $RunRowsTable, RunRowRecord> {
  $$RunRowsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $RunsTable _runIdTable(_$AppDatabase db) =>
      db.runs.createAlias('run_rows__run_id__runs__id');

  $$RunsTableProcessedTableManager get runId {
    final $_column = $_itemColumn<String>('run_id')!;

    final manager = $$RunsTableTableManager(
      $_db,
      $_db.runs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_runIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $EmployeesTable _employeeIdTable(_$AppDatabase db) =>
      db.employees.createAlias('run_rows__employee_id__employees__id');

  $$EmployeesTableProcessedTableManager get employeeId {
    final $_column = $_itemColumn<String>('employee_id')!;

    final manager = $$EmployeesTableTableManager(
      $_db,
      $_db.employees,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_employeeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$RunRowsTableFilterComposer
    extends Composer<_$AppDatabase, $RunRowsTable> {
  $$RunRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get employeeNameSnapshot => $composableBuilder(
    column: $table.employeeNameSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rank => $composableBuilder(
    column: $table.rank,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalMinor => $composableBuilder(
    column: $table.totalMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get approvedRowCount => $composableBuilder(
    column: $table.approvedRowCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get isActiveSnapshot => $composableBuilder(
    column: $table.isActiveSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  $$RunsTableFilterComposer get runId {
    final $$RunsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.runId,
      referencedTable: $db.runs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RunsTableFilterComposer(
            $db: $db,
            $table: $db.runs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$EmployeesTableFilterComposer get employeeId {
    final $$EmployeesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.employeeId,
      referencedTable: $db.employees,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EmployeesTableFilterComposer(
            $db: $db,
            $table: $db.employees,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RunRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $RunRowsTable> {
  $$RunRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get employeeNameSnapshot => $composableBuilder(
    column: $table.employeeNameSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rank => $composableBuilder(
    column: $table.rank,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalMinor => $composableBuilder(
    column: $table.totalMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get approvedRowCount => $composableBuilder(
    column: $table.approvedRowCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get isActiveSnapshot => $composableBuilder(
    column: $table.isActiveSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  $$RunsTableOrderingComposer get runId {
    final $$RunsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.runId,
      referencedTable: $db.runs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RunsTableOrderingComposer(
            $db: $db,
            $table: $db.runs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$EmployeesTableOrderingComposer get employeeId {
    final $$EmployeesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.employeeId,
      referencedTable: $db.employees,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EmployeesTableOrderingComposer(
            $db: $db,
            $table: $db.employees,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RunRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RunRowsTable> {
  $$RunRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get employeeNameSnapshot => $composableBuilder(
    column: $table.employeeNameSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<int> get rank =>
      $composableBuilder(column: $table.rank, builder: (column) => column);

  GeneratedColumn<int> get totalMinor => $composableBuilder(
    column: $table.totalMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get approvedRowCount => $composableBuilder(
    column: $table.approvedRowCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get isActiveSnapshot => $composableBuilder(
    column: $table.isActiveSnapshot,
    builder: (column) => column,
  );

  $$RunsTableAnnotationComposer get runId {
    final $$RunsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.runId,
      referencedTable: $db.runs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RunsTableAnnotationComposer(
            $db: $db,
            $table: $db.runs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$EmployeesTableAnnotationComposer get employeeId {
    final $$EmployeesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.employeeId,
      referencedTable: $db.employees,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EmployeesTableAnnotationComposer(
            $db: $db,
            $table: $db.employees,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RunRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RunRowsTable,
          RunRowRecord,
          $$RunRowsTableFilterComposer,
          $$RunRowsTableOrderingComposer,
          $$RunRowsTableAnnotationComposer,
          $$RunRowsTableCreateCompanionBuilder,
          $$RunRowsTableUpdateCompanionBuilder,
          (RunRowRecord, $$RunRowsTableReferences),
          RunRowRecord,
          PrefetchHooks Function({bool runId, bool employeeId})
        > {
  $$RunRowsTableTableManager(_$AppDatabase db, $RunRowsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RunRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RunRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RunRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> runId = const Value.absent(),
                Value<String> employeeId = const Value.absent(),
                Value<String> employeeNameSnapshot = const Value.absent(),
                Value<int> rank = const Value.absent(),
                Value<int> totalMinor = const Value.absent(),
                Value<int> approvedRowCount = const Value.absent(),
                Value<int> isActiveSnapshot = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RunRowsCompanion(
                id: id,
                runId: runId,
                employeeId: employeeId,
                employeeNameSnapshot: employeeNameSnapshot,
                rank: rank,
                totalMinor: totalMinor,
                approvedRowCount: approvedRowCount,
                isActiveSnapshot: isActiveSnapshot,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String runId,
                required String employeeId,
                required String employeeNameSnapshot,
                required int rank,
                required int totalMinor,
                required int approvedRowCount,
                required int isActiveSnapshot,
                Value<int> rowid = const Value.absent(),
              }) => RunRowsCompanion.insert(
                id: id,
                runId: runId,
                employeeId: employeeId,
                employeeNameSnapshot: employeeNameSnapshot,
                rank: rank,
                totalMinor: totalMinor,
                approvedRowCount: approvedRowCount,
                isActiveSnapshot: isActiveSnapshot,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RunRowsTable, RunRowRecord>(table),
                  $$RunRowsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({runId = false, employeeId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (runId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.runId,
                                referencedTable: $$RunRowsTableReferences
                                    ._runIdTable(db),
                                referencedColumn: $$RunRowsTableReferences
                                    ._runIdTable(db)
                                    .id,
                              )
                              as T;
                    }
                    if (employeeId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.employeeId,
                                referencedTable: $$RunRowsTableReferences
                                    ._employeeIdTable(db),
                                referencedColumn: $$RunRowsTableReferences
                                    ._employeeIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$RunRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RunRowsTable,
      RunRowRecord,
      $$RunRowsTableFilterComposer,
      $$RunRowsTableOrderingComposer,
      $$RunRowsTableAnnotationComposer,
      $$RunRowsTableCreateCompanionBuilder,
      $$RunRowsTableUpdateCompanionBuilder,
      (RunRowRecord, $$RunRowsTableReferences),
      RunRowRecord,
      PrefetchHooks Function({bool runId, bool employeeId})
    >;
typedef $$RunIssuesTableCreateCompanionBuilder =
    RunIssuesCompanion Function({
      required String id,
      required String runId,
      required String issueCode,
      required String severity,
      Value<String?> locationJson,
      required String paramsJson,
      required int confirmed,
      Value<String?> resolutionReason,
      Value<String?> resolvedBy,
      Value<String?> resolvedAt,
      Value<int> rowid,
    });
typedef $$RunIssuesTableUpdateCompanionBuilder =
    RunIssuesCompanion Function({
      Value<String> id,
      Value<String> runId,
      Value<String> issueCode,
      Value<String> severity,
      Value<String?> locationJson,
      Value<String> paramsJson,
      Value<int> confirmed,
      Value<String?> resolutionReason,
      Value<String?> resolvedBy,
      Value<String?> resolvedAt,
      Value<int> rowid,
    });

final class $$RunIssuesTableReferences
    extends BaseReferences<_$AppDatabase, $RunIssuesTable, RunIssueRecord> {
  $$RunIssuesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $RunsTable _runIdTable(_$AppDatabase db) =>
      db.runs.createAlias('run_issues__run_id__runs__id');

  $$RunsTableProcessedTableManager get runId {
    final $_column = $_itemColumn<String>('run_id')!;

    final manager = $$RunsTableTableManager(
      $_db,
      $_db.runs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_runIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$RunIssuesTableFilterComposer
    extends Composer<_$AppDatabase, $RunIssuesTable> {
  $$RunIssuesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get issueCode => $composableBuilder(
    column: $table.issueCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get severity => $composableBuilder(
    column: $table.severity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get locationJson => $composableBuilder(
    column: $table.locationJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paramsJson => $composableBuilder(
    column: $table.paramsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get confirmed => $composableBuilder(
    column: $table.confirmed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resolutionReason => $composableBuilder(
    column: $table.resolutionReason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resolvedBy => $composableBuilder(
    column: $table.resolvedBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$RunsTableFilterComposer get runId {
    final $$RunsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.runId,
      referencedTable: $db.runs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RunsTableFilterComposer(
            $db: $db,
            $table: $db.runs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RunIssuesTableOrderingComposer
    extends Composer<_$AppDatabase, $RunIssuesTable> {
  $$RunIssuesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get issueCode => $composableBuilder(
    column: $table.issueCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get severity => $composableBuilder(
    column: $table.severity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get locationJson => $composableBuilder(
    column: $table.locationJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paramsJson => $composableBuilder(
    column: $table.paramsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get confirmed => $composableBuilder(
    column: $table.confirmed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resolutionReason => $composableBuilder(
    column: $table.resolutionReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resolvedBy => $composableBuilder(
    column: $table.resolvedBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$RunsTableOrderingComposer get runId {
    final $$RunsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.runId,
      referencedTable: $db.runs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RunsTableOrderingComposer(
            $db: $db,
            $table: $db.runs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RunIssuesTableAnnotationComposer
    extends Composer<_$AppDatabase, $RunIssuesTable> {
  $$RunIssuesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get issueCode =>
      $composableBuilder(column: $table.issueCode, builder: (column) => column);

  GeneratedColumn<String> get severity =>
      $composableBuilder(column: $table.severity, builder: (column) => column);

  GeneratedColumn<String> get locationJson => $composableBuilder(
    column: $table.locationJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get paramsJson => $composableBuilder(
    column: $table.paramsJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get confirmed =>
      $composableBuilder(column: $table.confirmed, builder: (column) => column);

  GeneratedColumn<String> get resolutionReason => $composableBuilder(
    column: $table.resolutionReason,
    builder: (column) => column,
  );

  GeneratedColumn<String> get resolvedBy => $composableBuilder(
    column: $table.resolvedBy,
    builder: (column) => column,
  );

  GeneratedColumn<String> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => column,
  );

  $$RunsTableAnnotationComposer get runId {
    final $$RunsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.runId,
      referencedTable: $db.runs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RunsTableAnnotationComposer(
            $db: $db,
            $table: $db.runs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RunIssuesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RunIssuesTable,
          RunIssueRecord,
          $$RunIssuesTableFilterComposer,
          $$RunIssuesTableOrderingComposer,
          $$RunIssuesTableAnnotationComposer,
          $$RunIssuesTableCreateCompanionBuilder,
          $$RunIssuesTableUpdateCompanionBuilder,
          (RunIssueRecord, $$RunIssuesTableReferences),
          RunIssueRecord,
          PrefetchHooks Function({bool runId})
        > {
  $$RunIssuesTableTableManager(_$AppDatabase db, $RunIssuesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RunIssuesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RunIssuesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RunIssuesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> runId = const Value.absent(),
                Value<String> issueCode = const Value.absent(),
                Value<String> severity = const Value.absent(),
                Value<String?> locationJson = const Value.absent(),
                Value<String> paramsJson = const Value.absent(),
                Value<int> confirmed = const Value.absent(),
                Value<String?> resolutionReason = const Value.absent(),
                Value<String?> resolvedBy = const Value.absent(),
                Value<String?> resolvedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RunIssuesCompanion(
                id: id,
                runId: runId,
                issueCode: issueCode,
                severity: severity,
                locationJson: locationJson,
                paramsJson: paramsJson,
                confirmed: confirmed,
                resolutionReason: resolutionReason,
                resolvedBy: resolvedBy,
                resolvedAt: resolvedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String runId,
                required String issueCode,
                required String severity,
                Value<String?> locationJson = const Value.absent(),
                required String paramsJson,
                required int confirmed,
                Value<String?> resolutionReason = const Value.absent(),
                Value<String?> resolvedBy = const Value.absent(),
                Value<String?> resolvedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RunIssuesCompanion.insert(
                id: id,
                runId: runId,
                issueCode: issueCode,
                severity: severity,
                locationJson: locationJson,
                paramsJson: paramsJson,
                confirmed: confirmed,
                resolutionReason: resolutionReason,
                resolvedBy: resolvedBy,
                resolvedAt: resolvedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RunIssuesTable, RunIssueRecord>(table),
                  $$RunIssuesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({runId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (runId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.runId,
                                referencedTable: $$RunIssuesTableReferences
                                    ._runIdTable(db),
                                referencedColumn: $$RunIssuesTableReferences
                                    ._runIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$RunIssuesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RunIssuesTable,
      RunIssueRecord,
      $$RunIssuesTableFilterComposer,
      $$RunIssuesTableOrderingComposer,
      $$RunIssuesTableAnnotationComposer,
      $$RunIssuesTableCreateCompanionBuilder,
      $$RunIssuesTableUpdateCompanionBuilder,
      (RunIssueRecord, $$RunIssuesTableReferences),
      RunIssueRecord,
      PrefetchHooks Function({bool runId})
    >;
typedef $$AuditLogTableCreateCompanionBuilder =
    AuditLogCompanion Function({
      Value<int> seq,
      required String id,
      required String occurredAt,
      required String actorId,
      required String actorRole,
      required String actionCode,
      required String entityType,
      required String entityId,
      required String metadataJson,
      required String prevHash,
      required String entryHash,
    });
typedef $$AuditLogTableUpdateCompanionBuilder =
    AuditLogCompanion Function({
      Value<int> seq,
      Value<String> id,
      Value<String> occurredAt,
      Value<String> actorId,
      Value<String> actorRole,
      Value<String> actionCode,
      Value<String> entityType,
      Value<String> entityId,
      Value<String> metadataJson,
      Value<String> prevHash,
      Value<String> entryHash,
    });

class $$AuditLogTableFilterComposer
    extends Composer<_$AppDatabase, $AuditLogTable> {
  $$AuditLogTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actorId => $composableBuilder(
    column: $table.actorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actorRole => $composableBuilder(
    column: $table.actorRole,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actionCode => $composableBuilder(
    column: $table.actionCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get prevHash => $composableBuilder(
    column: $table.prevHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entryHash => $composableBuilder(
    column: $table.entryHash,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AuditLogTableOrderingComposer
    extends Composer<_$AppDatabase, $AuditLogTable> {
  $$AuditLogTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actorId => $composableBuilder(
    column: $table.actorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actorRole => $composableBuilder(
    column: $table.actorRole,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actionCode => $composableBuilder(
    column: $table.actionCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get prevHash => $composableBuilder(
    column: $table.prevHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entryHash => $composableBuilder(
    column: $table.entryHash,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AuditLogTableAnnotationComposer
    extends Composer<_$AppDatabase, $AuditLogTable> {
  $$AuditLogTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get seq =>
      $composableBuilder(column: $table.seq, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get actorId =>
      $composableBuilder(column: $table.actorId, builder: (column) => column);

  GeneratedColumn<String> get actorRole =>
      $composableBuilder(column: $table.actorRole, builder: (column) => column);

  GeneratedColumn<String> get actionCode => $composableBuilder(
    column: $table.actionCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get prevHash =>
      $composableBuilder(column: $table.prevHash, builder: (column) => column);

  GeneratedColumn<String> get entryHash =>
      $composableBuilder(column: $table.entryHash, builder: (column) => column);
}

class $$AuditLogTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AuditLogTable,
          AuditLogRow,
          $$AuditLogTableFilterComposer,
          $$AuditLogTableOrderingComposer,
          $$AuditLogTableAnnotationComposer,
          $$AuditLogTableCreateCompanionBuilder,
          $$AuditLogTableUpdateCompanionBuilder,
          (
            AuditLogRow,
            BaseReferences<_$AppDatabase, $AuditLogTable, AuditLogRow>,
          ),
          AuditLogRow,
          PrefetchHooks Function()
        > {
  $$AuditLogTableTableManager(_$AppDatabase db, $AuditLogTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AuditLogTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AuditLogTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AuditLogTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> seq = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> occurredAt = const Value.absent(),
                Value<String> actorId = const Value.absent(),
                Value<String> actorRole = const Value.absent(),
                Value<String> actionCode = const Value.absent(),
                Value<String> entityType = const Value.absent(),
                Value<String> entityId = const Value.absent(),
                Value<String> metadataJson = const Value.absent(),
                Value<String> prevHash = const Value.absent(),
                Value<String> entryHash = const Value.absent(),
              }) => AuditLogCompanion(
                seq: seq,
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
          createCompanionCallback:
              ({
                Value<int> seq = const Value.absent(),
                required String id,
                required String occurredAt,
                required String actorId,
                required String actorRole,
                required String actionCode,
                required String entityType,
                required String entityId,
                required String metadataJson,
                required String prevHash,
                required String entryHash,
              }) => AuditLogCompanion.insert(
                seq: seq,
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
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AuditLogTable, AuditLogRow>(table),
                  BaseReferences<_$AppDatabase, $AuditLogTable, AuditLogRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AuditLogTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AuditLogTable,
      AuditLogRow,
      $$AuditLogTableFilterComposer,
      $$AuditLogTableOrderingComposer,
      $$AuditLogTableAnnotationComposer,
      $$AuditLogTableCreateCompanionBuilder,
      $$AuditLogTableUpdateCompanionBuilder,
      (AuditLogRow, BaseReferences<_$AppDatabase, $AuditLogTable, AuditLogRow>),
      AuditLogRow,
      PrefetchHooks Function()
    >;
typedef $$SettingsTableCreateCompanionBuilder =
    SettingsCompanion Function({
      required String key,
      required String valueJson,
      required String updatedAt,
      Value<int> rowid,
    });
typedef $$SettingsTableUpdateCompanionBuilder =
    SettingsCompanion Function({
      Value<String> key,
      Value<String> valueJson,
      Value<String> updatedAt,
      Value<int> rowid,
    });

class $$SettingsTableFilterComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get valueJson => $composableBuilder(
    column: $table.valueJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get valueJson => $composableBuilder(
    column: $table.valueJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get valueJson =>
      $composableBuilder(column: $table.valueJson, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$SettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettingsTable,
          SettingRow,
          $$SettingsTableFilterComposer,
          $$SettingsTableOrderingComposer,
          $$SettingsTableAnnotationComposer,
          $$SettingsTableCreateCompanionBuilder,
          $$SettingsTableUpdateCompanionBuilder,
          (
            SettingRow,
            BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>,
          ),
          SettingRow,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableManager(_$AppDatabase db, $SettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> valueJson = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SettingsCompanion(
                key: key,
                valueJson: valueJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String valueJson,
                required String updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => SettingsCompanion.insert(
                key: key,
                valueJson: valueJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingsTable, SettingRow>(table),
                  BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettingsTable,
      SettingRow,
      $$SettingsTableFilterComposer,
      $$SettingsTableOrderingComposer,
      $$SettingsTableAnnotationComposer,
      $$SettingsTableCreateCompanionBuilder,
      $$SettingsTableUpdateCompanionBuilder,
      (SettingRow, BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>),
      SettingRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$AppMetaTableTableManager get appMeta =>
      $$AppMetaTableTableManager(_db, _db.appMeta);
  $$EmployeesTableTableManager get employees =>
      $$EmployeesTableTableManager(_db, _db.employees);
  $$EmployeeAliasesTableTableManager get employeeAliases =>
      $$EmployeeAliasesTableTableManager(_db, _db.employeeAliases);
  $$ParserProfilesTableTableManager get parserProfiles =>
      $$ParserProfilesTableTableManager(_db, _db.parserProfiles);
  $$RunsTableTableManager get runs => $$RunsTableTableManager(_db, _db.runs);
  $$RunRowsTableTableManager get runRows =>
      $$RunRowsTableTableManager(_db, _db.runRows);
  $$RunIssuesTableTableManager get runIssues =>
      $$RunIssuesTableTableManager(_db, _db.runIssues);
  $$AuditLogTableTableManager get auditLog =>
      $$AuditLogTableTableManager(_db, _db.auditLog);
  $$SettingsTableTableManager get settings =>
      $$SettingsTableTableManager(_db, _db.settings);
}
