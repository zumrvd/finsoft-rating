import 'package:flutter/material.dart';

/// Shared layout of a main page: a heading and its body, padded and
/// scrollable so large text never overflows at the minimum window size.
final class PageFrame extends StatelessWidget {
  /// Creates a [PageFrame].
  const PageFrame({required this.title, required this.child, super.key});

  /// Page heading (from `app_az.arb`).
  final String title;

  /// Page content.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}
