import 'package:flutter/material.dart';

/// Root widget for the FinSoft Rating Windows desktop application.
class FinSoftRatingApp extends StatelessWidget {
  /// Creates the root application widget.
  const FinSoftRatingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FinSoft Rating',
      theme: ThemeData(useMaterial3: true),
      home: const Scaffold(
        body: Center(
          // Temporary hard-coded Azerbaijani text; S21 moves all user-facing text to lib/l10n/app_az.arb.
          child: Text('FinSoft Rating (ilkin skelet)'),
        ),
      ),
    );
  }
}
