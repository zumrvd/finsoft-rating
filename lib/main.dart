import 'dart:io';

import 'package:finsoft_rating/app/app.dart';
import 'package:finsoft_rating/app/error_boundary.dart';
import 'package:finsoft_rating/app/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();
  installErrorHandlers(
    (error, _) =>
        container.read(unexpectedErrorProvider.notifier).report(error),
  );
  if (Platform.isWindows) {
    await windowManager.ensureInitialized();
    final options = WindowOptions(
      title: container.read(appLocalizationsProvider).appTitle,
      size: const Size(1280, 800),
      minimumSize: minWindowSize,
      center: true,
    );
    await windowManager.waitUntilReadyToShow(options, () async {
      await windowManager.show();
      await windowManager.focus();
    });
  }
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const FinSoftRatingApp(),
    ),
  );
}
