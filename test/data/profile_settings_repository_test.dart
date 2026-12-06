import 'dart:convert';

import 'package:finsoft_rating/application/ports/actor.dart';
import 'package:finsoft_rating/application/ports/app_failure.dart';
import 'package:finsoft_rating/application/ports/clock.dart';
import 'package:finsoft_rating/data/audit/audit_log_service.dart';
import 'package:finsoft_rating/data/db/app_database.dart';
import 'package:finsoft_rating/data/repositories/drift_profile_repository.dart';
import 'package:finsoft_rating/data/repositories/drift_settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';
import 'package:sqlite3/sqlite3.dart';

final class _FakeClock implements Clock {
  _FakeClock(this._now);

  DateTime _now;

  @override
  DateTime nowUtc() {
    final current = _now;
    _now = _now.add(const Duration(seconds: 1));
    return current;
  }
}

const _actor = Actor(id: 'op-1', role: 'operator');

({
  AppDatabase db,
  AuditLogService audit,
  DriftProfileRepository profiles,
  DriftSettingsRepository settings,
})
_build() {
  final clock = _FakeClock(DateTime.utc(2026, 12, 6, 9));
  var seq = 0;
  String nextId() => 'id-${++seq}';
  final db = AppDatabase.inMemory(nowUtc: clock.nowUtc);
  final audit = AuditLogService(db, nowUtc: clock.nowUtc, nextId: nextId);
  return (
    db: db,
    audit: audit,
    profiles: DriftProfileRepository(db, audit, clock, nextId: nextId),
    settings: DriftSettingsRepository(db, audit, clock),
  );
}

T _ok<T>(Result<T, AppFailure> r) => switch (r) {
  Ok(:final value) => value,
  Err(:final error) => throw StateError('expected Ok, got $error'),
};

void main() {
  group('DriftProfileRepository', () {
    test('no profile yet: getActiveProfile fails closed', () async {
      final f = _build();
      addTearDown(f.db.close);

      final r = await f.profiles.getActiveProfile();
      expect(
        r,
        isA<Err<Object?, AppFailure>>().having(
          (e) => (e.error as ProfileFailure).code,
          'code',
          ProfileFailureCode.noActiveProfile,
        ),
      );
    });

    test('default profile is created once, uses mock statuses only', () async {
      final f = _build();
      addTearDown(f.db.close);

      final first = _ok(await f.profiles.ensureDefaultProfileExists(_actor));
      final second = _ok(await f.profiles.ensureDefaultProfileExists(_actor));

      expect(second.id, first.id);
      expect(first.versionNo, 1);
      expect(first.isActive, isTrue);
      final config = jsonDecode(first.configJson) as Map<String, Object?>;
      expect(config['approvedStatuses'], ['approved']);
      expect(config['excludedStatuses'], ['cancelled']);
      expect(_ok(await f.profiles.listProfiles()), hasLength(1));
    });

    test(
      'new versions increment, old ones stay readable and inactive',
      () async {
        final f = _build();
        addTearDown(f.db.close);
        final v1 = _ok(await f.profiles.ensureDefaultProfileExists(_actor));

        final v2 = _ok(
          await f.profiles.saveNewProfileVersion(
            name: ' Mock profil ',
            configJson: '{"approvedStatuses":["approved","ok"]}',
            actor: _actor,
          ),
        );
        final v3 = _ok(
          await f.profiles.saveNewProfileVersion(
            name: 'Mock profil',
            configJson: '{"approvedStatuses":["ok"]}',
            actor: _actor,
          ),
        );

        expect(v2.versionNo, 2);
        expect(v2.name, 'Mock profil');
        expect(v3.versionNo, 3);
        expect(_ok(await f.profiles.getActiveProfile()).id, v3.id);

        final oldV1 = _ok(await f.profiles.getProfileById(v1.id));
        expect(oldV1.isActive, isFalse);
        expect(oldV1.configJson, v1.configJson);
        final oldV2 = _ok(await f.profiles.getProfileById(v2.id));
        expect(oldV2.isActive, isFalse);
        expect(oldV2.configJson, '{"approvedStatuses":["approved","ok"]}');

        final all = _ok(await f.profiles.listProfiles());
        expect(all.map((p) => p.versionNo), [3, 2, 1]);
        expect(all.where((p) => p.isActive), hasLength(1));
        expect((await f.audit.verifyChain()).isValid, isTrue);
      },
    );

    test('rejects empty name, non-object JSON and unknown ID', () async {
      final f = _build();
      addTearDown(f.db.close);

      Matcher fails(ProfileFailureCode c) => isA<Err<Object?, AppFailure>>()
          .having((e) => (e.error as ProfileFailure).code, 'code', c);

      expect(
        await f.profiles.saveNewProfileVersion(
          name: '  ',
          configJson: '{}',
          actor: _actor,
        ),
        fails(ProfileFailureCode.emptyName),
      );
      for (final bad in ['', 'not json', '[1,2]', '"x"']) {
        expect(
          await f.profiles.saveNewProfileVersion(
            name: 'Mock',
            configJson: bad,
            actor: _actor,
          ),
          fails(ProfileFailureCode.invalidConfigJson),
          reason: bad,
        );
      }
      expect(
        await f.profiles.getProfileById('missing'),
        fails(ProfileFailureCode.profileNotFound),
      );
      expect(_ok(await f.profiles.listProfiles()), isEmpty);
    });
  });

  group('parser_profiles immutability (SQLite)', () {
    test('content of a stored version cannot be changed or deleted', () async {
      final f = _build();
      addTearDown(f.db.close);
      final v1 = _ok(await f.profiles.ensureDefaultProfileExists(_actor));
      final aborts = throwsA(isA<SqliteException>());

      for (final sql in [
        "UPDATE parser_profiles SET config_json = '{}' WHERE id = '${v1.id}';",
        "UPDATE parser_profiles SET name = 'x' WHERE id = '${v1.id}';",
        "UPDATE parser_profiles SET version_no = 9 WHERE id = '${v1.id}';",
        "DELETE FROM parser_profiles WHERE id = '${v1.id}';",
      ]) {
        await expectLater(f.db.customStatement(sql), aborts, reason: sql);
      }
      expect(
        _ok(await f.profiles.getProfileById(v1.id)).configJson,
        v1.configJson,
      );
    });

    test('at most one active version and unique version numbers', () async {
      final f = _build();
      addTearDown(f.db.close);
      _ok(await f.profiles.ensureDefaultProfileExists(_actor));
      final aborts = throwsA(isA<SqliteException>());

      await expectLater(
        f.db.customStatement(
          "INSERT INTO parser_profiles (id, version_no, name, config_json, "
          "is_active, created_at) VALUES ('raw-1', 2, 'x', '{}', 1, "
          "'2026-12-06T09:00:00.000Z');",
        ),
        aborts,
      );
      await expectLater(
        f.db.customStatement(
          "INSERT INTO parser_profiles (id, version_no, name, config_json, "
          "is_active, created_at) VALUES ('raw-2', 1, 'x', '{}', 0, "
          "'2026-12-06T09:00:00.000Z');",
        ),
        aborts,
      );
    });
  });

  group('DriftSettingsRepository', () {
    Matcher fails(SettingsFailureCode c) => isA<Err<Object?, AppFailure>>()
        .having((e) => (e.error as SettingsFailure).code, 'code', c);

    test('unset keys read as defaults', () async {
      final f = _build();
      addTearDown(f.db.close);

      final s = _ok(await f.settings.load());

      expect(
        s.perRowCeilingMinor,
        RatingSettings.defaultPerRowCeilingMinorUnits,
      );
      expect(s.tieBreakerMode, TieBreakerMode.azerbaijaniAlphabetThenId);
      expect(s.fileTotalScope, FileTotalScope.approvedPlusUserExcluded);
      expect(s.currencySymbol, '₼');
      expect(s.exportDir, isNull);
      expect(s.archiveDir, isNull);
      expect(s.backupDir, isNull);
      expect(s.secondaryBackupDir, isNull);
      expect(s.flagZeroAmounts, isTrue);
    });

    test('every key round-trips and survives a reload', () async {
      final f = _build();
      addTearDown(f.db.close);

      Future<void> set(String key, Object? value) async =>
          _ok(await f.settings.setValue(key: key, value: value, actor: _actor));

      await set('perRowCeilingMinor', 500000);
      await set('tieBreakerMode', 'azerbaijaniAlphabetThenId');
      await set('fileTotalScope', 'allDetailRows');
      await set('currencySymbol', 'AZN');
      await set('exportDir', r'C:\Mock\Export');
      await set('archiveDir', r'C:\Mock\Archive');
      await set('backupDir', r'C:\Mock\Backup');
      await set('secondaryBackupDir', r'D:\Mock\Backup2');
      await set('flagZeroAmounts', false);

      final s = _ok(await f.settings.load());
      expect(s.perRowCeilingMinor, 500000);
      expect(s.fileTotalScope, FileTotalScope.allDetailRows);
      expect(s.currencySymbol, 'AZN');
      expect(s.exportDir, r'C:\Mock\Export');
      expect(s.archiveDir, r'C:\Mock\Archive');
      expect(s.backupDir, r'C:\Mock\Backup');
      expect(s.secondaryBackupDir, r'D:\Mock\Backup2');
      expect(s.flagZeroAmounts, isFalse);

      await set('exportDir', null);
      await set('perRowCeilingMinor', null);
      final reset = _ok(await f.settings.load());
      expect(reset.exportDir, isNull);
      expect(
        reset.perRowCeilingMinor,
        RatingSettings.defaultPerRowCeilingMinorUnits,
      );
    });

    test('rejects invalid values and unknown keys, storing nothing', () async {
      final f = _build();
      addTearDown(f.db.close);

      final cases = <(String, Object?, SettingsFailureCode)>[
        ('perRowCeilingMinor', -1, SettingsFailureCode.invalidValue),
        ('perRowCeilingMinor', 12.5, SettingsFailureCode.invalidValue),
        ('perRowCeilingMinor', '100', SettingsFailureCode.invalidValue),
        ('fileTotalScope', 'everything', SettingsFailureCode.invalidValue),
        ('tieBreakerMode', 'random', SettingsFailureCode.invalidValue),
        ('currencySymbol', '  ', SettingsFailureCode.invalidValue),
        ('currencySymbol', '=1+1', SettingsFailureCode.invalidValue),
        ('currencySymbol', null, SettingsFailureCode.invalidValue),
        ('exportDir', '   ', SettingsFailureCode.invalidValue),
        ('exportDir', 'C:\\a\nb', SettingsFailureCode.invalidValue),
        ('flagZeroAmounts', 'yes', SettingsFailureCode.invalidValue),
        ('autoLockMinutes', 5, SettingsFailureCode.unknownKey),
        ('archiveRetentionMonths', 12, SettingsFailureCode.unknownKey),
        ('approvedStatuses', ['ok'], SettingsFailureCode.unknownKey),
      ];
      for (final (key, value, code) in cases) {
        expect(
          await f.settings.setValue(key: key, value: value, actor: _actor),
          fails(code),
          reason: '$key=$value',
        );
      }
      expect(await f.db.select(f.db.settings).get(), isEmpty);
      expect(await f.db.select(f.db.auditLog).get(), isEmpty);
    });

    test(
      'a tampered stored value or unknown stored key fails closed',
      () async {
        final f = _build();
        addTearDown(f.db.close);
        await f.db.customStatement(
          "INSERT INTO settings (key, value_json, updated_at) VALUES "
          "('perRowCeilingMinor', '-5', '2026-12-06T09:00:00.000Z');",
        );
        expect(
          await f.settings.load(),
          fails(SettingsFailureCode.invalidValue),
        );

        await f.db.customStatement('DELETE FROM settings;');
        await f.db.customStatement(
          "INSERT INTO settings (key, value_json, updated_at) VALUES "
          "('autoLockMinutes', '5', '2026-12-06T09:00:00.000Z');",
        );
        expect(await f.settings.load(), fails(SettingsFailureCode.unknownKey));
      },
    );

    test('audit entry carries the key name only, never the value', () async {
      final f = _build();
      addTearDown(f.db.close);
      _ok(
        await f.settings.setValue(
          key: 'exportDir',
          value: r'C:\Mock\Gizli',
          actor: _actor,
        ),
      );
      _ok(
        await f.settings.setValue(
          key: 'perRowCeilingMinor',
          value: 424242,
          actor: _actor,
        ),
      );

      final entries = await f.db.select(f.db.auditLog).get();
      expect(
        entries.map((e) => e.actionCode),
        everyElement('settings_updated'),
      );
      expect(entries.map((e) => e.entityId), [
        'exportDir',
        'perRowCeilingMinor',
      ]);
      for (final e in entries) {
        expect(e.metadataJson, isNot(contains('Gizli')));
        expect(e.metadataJson, isNot(contains('424242')));
      }
      expect((await f.audit.verifyChain()).isValid, isTrue);
    });
  });
}
