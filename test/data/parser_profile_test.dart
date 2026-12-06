import 'dart:convert';

import 'package:finsoft_rating/application/ports/app_failure.dart';
import 'package:finsoft_rating/application/ports/parser_profile.dart';
import 'package:finsoft_rating/data/repositories/drift_profile_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';

ParserProfile _ok(Result<ParserProfile, ProfileFailure> r) => switch (r) {
  Ok(:final value) => value,
  Err(:final error) => fail('expected Ok, got ${error.detailCode}'),
};

ProfileFailure _err(Result<ParserProfile, ProfileFailure> r) => switch (r) {
  Ok() => fail('expected Err'),
  Err(:final error) => error,
};

Map<String, Object?> _defaultJson() =>
    ParserProfile.defaultMockProfile().toJson();

void main() {
  group('ParserProfile.defaultMockProfile', () {
    test('matches finsoft_mock_basic.xlsx and the A-007 mock statuses', () {
      final p = ParserProfile.defaultMockProfile();
      expect(p.sheetName, isNull);
      expect(p.headerSearchMaxRows, 30);
      expect(p.maxDataRows, 50000);
      expect(p.columnAliases[SalesColumn.employeeName], ['Employee']);
      expect(p.columnAliases[SalesColumn.amount], ['Amount']);
      expect(p.columnAliases[SalesColumn.date], ['Date']);
      expect(p.columnAliases[SalesColumn.status], ['Status']);
      expect(p.columnAliases[SalesColumn.employeeId], isEmpty);
      expect(p.columnAliases[SalesColumn.saleId], isEmpty);
      expect(p.approvedStatuses, {'approved'});
      expect(p.excludedStatuses, {'cancelled'});
      expect(p.dateFormats, [DatePattern.isoYearMonthDay]);
      expect(p.excelSerialDates, isTrue);
      expect(p.allowTimeOfDay, isFalse);
      expect(p.totalRowLabels, ['total', 'cəmi', 'yekun', 'ümumi']);
      expect(p.moneyFormat.decimalSeparator, '.');
      expect(p.moneyFormat.thousandsSeparators, {','});
      expect(p.moneyFormat.currencySymbols, {'₼'});
    });

    test('feeds RatingSettings as the single source of status words', () {
      final p = ParserProfile.defaultMockProfile();
      final settings = RatingSettings(
        approvedStatuses: p.approvedStatuses,
        excludedStatuses: p.excludedStatuses,
      );
      expect(settings.approvedStatuses, {'approved'});
      expect(settings.excludedStatuses, {'cancelled'});
    });
  });

  group('ParserProfile JSON', () {
    test('round-trips every field through a JSON string', () {
      final original = ParserProfile(
        sheetName: 'Satışlar',
        headerSearchMaxRows: 12,
        maxDataRows: 900,
        columnAliases: const {
          SalesColumn.employeeName: ['İşçi', 'Employee'],
          SalesColumn.amount: ['Məbləğ'],
          SalesColumn.date: ['Tarix'],
          SalesColumn.status: ['Status'],
          SalesColumn.employeeId: ['Kod'],
          SalesColumn.saleId: ['Sənəd'],
        },
        approvedStatuses: const {'approved', 'ok'},
        excludedStatuses: const {'cancelled'},
        decimalSeparator: ',',
        thousandsSeparators: const {' ', ' '},
        currencySymbols: const {'₼', 'AZN'},
        dateFormats: const [
          DatePattern.dayMonthYearDot,
          DatePattern.isoYearMonthDay,
        ],
        excelSerialDates: false,
        allowTimeOfDay: true,
        totalRowLabels: const ['cəmi'],
      );
      final text = jsonEncode(original.toJson());
      final back = _ok(ParserProfile.fromJsonString(text));
      expect(back.toJson(), original.toJson());
      expect(back.sheetName, 'Satışlar');
      expect(back.dateFormats, [
        DatePattern.dayMonthYearDot,
        DatePattern.isoYearMonthDay,
      ]);
      expect(back.moneyFormat.thousandsSeparators, {' ', ' '});
      expect(
        back.toJson()['configVersion'],
        ParserProfile.currentConfigVersion,
      );
    });

    test('the S15 built-in v1 config parses with mock defaults', () {
      final p = _ok(
        ParserProfile.fromJson(DriftProfileRepository.defaultConfig),
      );
      expect(p.toJson(), _defaultJson());
    });

    test('missing keys take the mock defaults', () {
      final p = _ok(ParserProfile.fromJson({'configVersion': 2}));
      expect(p.toJson(), _defaultJson());
    });

    final bad = <String, Object?>{
      'not an object': <Object?>[1],
      'unknown key (typo)': {..._defaultJson(), 'columnAlias': <Object?>{}},
      'future configVersion': {..._defaultJson(), 'configVersion': 99},
      'configVersion missing': () {
        final m = _defaultJson()..remove('configVersion');
        return m;
      }(),
      'headerSearchMaxRows 0': {..._defaultJson(), 'headerSearchMaxRows': 0},
      'headerSearchMaxRows 101': {
        ..._defaultJson(),
        'headerSearchMaxRows': 101,
      },
      'maxDataRows 0': {..._defaultJson(), 'maxDataRows': 0},
      'maxDataRows as text': {..._defaultJson(), 'maxDataRows': '50000'},
      'empty required alias list': {
        ..._defaultJson(),
        'columnAliases': {
          'employeeName': <String>[],
          'amount': ['Amount'],
          'date': ['Date'],
        },
      },
      'blank alias': {
        ..._defaultJson(),
        'columnAliases': {
          'employeeName': ['  '],
          'amount': ['Amount'],
          'date': ['Date'],
        },
      },
      'alias shared by two columns (folded)': {
        ..._defaultJson(),
        'columnAliases': {
          'employeeName': ['Employee'],
          'amount': ['Amount'],
          'date': ['Date'],
          'status': ['EMPLOYEE'],
        },
      },
      'unknown column key': {
        ..._defaultJson(),
        'columnAliases': {
          'employeeName': ['Employee'],
          'amount': ['Amount'],
          'date': ['Date'],
          'branch': ['Filial'],
        },
      },
      'empty approved statuses': {
        ..._defaultJson(),
        'approvedStatuses': <String>[],
      },
      'status both approved and excluded (folded)': {
        ..._defaultJson(),
        'approvedStatuses': ['approved'],
        'excludedStatuses': ['APPROVED'],
      },
      'invalid decimal separator': {
        ..._defaultJson(),
        'numberFormat': {
          'decimalSeparator': '1',
          'thousandsSeparators': <String>[],
          'currencySymbols': <String>[],
        },
      },
      'unknown date pattern (no MM/dd guessing)': {
        ..._defaultJson(),
        'dateFormats': {
          'patterns': ['MM/dd/yyyy'],
          'excelSerial': true,
          'allowTimeOfDay': false,
        },
      },
      'no date source at all': {
        ..._defaultJson(),
        'dateFormats': {
          'patterns': <String>[],
          'excelSerial': false,
          'allowTimeOfDay': false,
        },
      },
      'blank total label': {
        ..._defaultJson(),
        'totalRowLabels': [' '],
      },
      'blank sheet name': {..._defaultJson(), 'sheetName': '  '},
    };
    for (final MapEntry(:key, :value) in bad.entries) {
      test('rejects $key as invalidConfigJson', () {
        final error = _err(ParserProfile.fromJson(value));
        expect(error.code, ProfileFailureCode.invalidConfigJson);
        expect(error.detailCode, isNotEmpty);
      });
    }

    test('rejects malformed JSON text', () {
      final error = _err(ParserProfile.fromJsonString('{"configVersion": '));
      expect(error.code, ProfileFailureCode.invalidConfigJson);
      expect(error.detailCode, 'json_syntax');
    });
  });
}
