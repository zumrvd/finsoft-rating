import 'package:finsoft_rating/app/failure_l10n.dart';
import 'package:finsoft_rating/app/startup.dart';
import 'package:finsoft_rating/application/ports/app_failure.dart';
import 'package:finsoft_rating/application/ports/backup_service.dart';
import 'package:finsoft_rating/application/ports/file_store.dart';
import 'package:finsoft_rating/application/ports/result_exporter.dart';
import 'package:finsoft_rating/application/ports/sales_source.dart';
import 'package:finsoft_rating/application/ports/share_actions.dart';
import 'package:finsoft_rating/application/use_cases/confirm_and_export.dart';
import 'package:finsoft_rating/application/use_cases/import_day.dart';
import 'package:finsoft_rating/data/excel/excel_gate_failure.dart';
import 'package:finsoft_rating/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

final class _OtherFailure extends AppFailure {
  const _OtherFailure();
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('az'));

  void expectSpecific(AppFailure failure) {
    final message = failureMessage(l10n, failure);
    expect(message.trim(), isNotEmpty, reason: '$failure');
    expect(message, isNot(l10n.failureUnknown), reason: '$failure');
  }

  test('every roster, run, profile and settings code has its own message', () {
    for (final c in RosterFailureCode.values) {
      expectSpecific(RosterFailure(code: c));
    }
    for (final c in RunFailureCode.values) {
      expectSpecific(RunFailure(code: c));
    }
    for (final c in ProfileFailureCode.values) {
      expectSpecific(ProfileFailure(code: c));
    }
    for (final c in SettingsFailureCode.values) {
      expectSpecific(SettingsFailure(code: c));
    }
  });

  test('every backup, export, file, sales and startup code has a message', () {
    for (final c in BackupFailureCode.values) {
      expectSpecific(BackupFailure(code: c, detailCode: 'x.db'));
    }
    for (final c in ExportFailureCode.values) {
      expectSpecific(ExportFailure(code: c));
    }
    for (final c in ExcelGateFailureCode.values) {
      expectSpecific(ExcelGateFailure(code: c));
    }
    for (final c in FileStoreFailureCode.values) {
      expectSpecific(FileStoreFailure(code: c));
    }
    for (final c in SalesSourceFailureCode.values) {
      expectSpecific(SalesSourceFailure(code: c));
    }
    for (final p in LayoutProblem.values) {
      expectSpecific(
        UnrecognizedLayoutFailure(
          problem: p,
          sheetName: null,
          sheetNames: const [],
          foundHeadersByRow: const {},
          expectedColumns: const {},
        ),
      );
    }
    for (final c in StartupFailureCode.values) {
      expectSpecific(StartupFailure(code: c));
    }
    for (final c in ImportFailureCode.values) {
      expectSpecific(ImportFailure(code: c));
    }
    for (final c in ExportFlowFailureCode.values) {
      expectSpecific(ExportFlowFailure(code: c));
    }
    for (final p in EditedFileProblem.values) {
      final message = failureMessage(
        l10n,
        EditedFileFailure(problem: p, cell: 'D7'),
      );
      expectSpecific(EditedFileFailure(problem: p, cell: 'D7'));
      // Every row-level problem names its cell.
      if (p.index >= EditedFileProblem.nameChanged.index) {
        expect(message, contains('D7'), reason: '$p');
      }
    }
    for (final c in ShareFailureCode.values) {
      expectSpecific(ShareFailure(code: c));
    }
  });

  test('messages read the ARB values', () {
    expect(
      failureMessage(
        l10n,
        const RosterFailure(code: RosterFailureCode.duplicateActiveName),
      ),
      l10n.failureRosterDuplicateActiveName,
    );
    expect(
      failureMessage(
        l10n,
        const ExportFailure(code: ExportFailureCode.roundTripMismatch),
      ),
      l10n.failureExportRoundTripMismatch,
    );
    expect(
      failureMessage(
        l10n,
        const StartupFailure(code: StartupFailureCode.auditChainBroken),
      ),
      l10n.startupFailureAuditChain,
    );
  });

  test('the kept safety copy names its file', () {
    expect(
      failureMessage(
        l10n,
        const BackupFailure(
          code: BackupFailureCode.restoreFailedSafetyCopyKept,
          detailCode: 'finsoft_rating.pre_restore.db',
        ),
      ),
      l10n.failureBackupRestoreSafetyCopyKept('finsoft_rating.pre_restore.db'),
    );
  });

  test('an unknown failure type gets the generic message', () {
    expect(failureMessage(l10n, const _OtherFailure()), l10n.failureUnknown);
  });
}
