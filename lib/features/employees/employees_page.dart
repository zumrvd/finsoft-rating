import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rating_core/rating_core.dart';

import '../../app/failure_l10n.dart';
import '../../app/providers.dart';
import '../../l10n/app_localizations.dart';
import '../page_frame.dart';

/// The Employees page (embeddable). S21 shows the roster size read through
/// the providers; S27–S28 add the list, edit, aliases and import.
final class EmployeesPage extends ConsumerWidget {
  /// Creates the [EmployeesPage].
  const EmployeesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final count = ref.watch(rosterCountProvider);
    final Widget body = switch (count) {
      AsyncData(value: Ok(:final value)) => Text(l10n.employeesCount(value)),
      AsyncData(value: Err(:final error)) => Text(failureMessage(l10n, error)),
      AsyncError(:final error) => Text(
        '${l10n.failureUnknown} ${l10n.errorCode(error.runtimeType.toString())}',
      ),
      _ => Text(l10n.employeesLoading),
    };
    return PageFrame(title: l10n.employeesPageTitle, child: body);
  }
}
