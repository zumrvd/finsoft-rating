import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rating_core/rating_core.dart';

import '../../../app/providers.dart';
import '../../../l10n/app_localizations.dart';
import '../rating_controller.dart';
import '../rating_state.dart';

/// The `idle` view: a drop zone, the primary "Fayl seç" button, the format
/// hint and the latest finalized run.
final class DropIntakeView extends ConsumerStatefulWidget {
  /// Creates a [DropIntakeView].
  const DropIntakeView({required this.notice, super.key});

  /// Note about the last drop, if any.
  final RatingNotice? notice;

  @override
  ConsumerState<DropIntakeView> createState() => _DropIntakeViewState();
}

final class _DropIntakeViewState extends ConsumerState<DropIntakeView> {
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final controller = ref.read(ratingControllerProvider.notifier);
    final latest = ref.watch(latestFinalRunProvider);
    final latestText = switch (latest) {
      AsyncData(value: Ok(value: final run?)) => l10n.ratingLastFinal(
        run.runDate.toIsoString(),
        run.versionNo,
      ),
      AsyncData(value: Ok(value: null)) => l10n.ratingNoFinalYet,
      _ => null,
    };
    return DropTarget(
      onDragEntered: (_) => setState(() => _dragging = true),
      onDragExited: (_) => setState(() => _dragging = false),
      onDragDone: (details) {
        setState(() => _dragging = false);
        // A folder makes the whole drop invalid (empty list).
        final files = details.files;
        final paths = [
          for (final f in files)
            if (f is! DropItemDirectory) f.path,
        ];
        controller.filesDropped(
          paths.length == files.length ? paths : const [],
        );
      },
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: _dragging
                  ? theme.colorScheme.primaryContainer
                  : theme.colorScheme.surfaceContainerLow,
              border: Border.all(
                color: _dragging
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outline,
                width: 2,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.upload_file,
                    size: 56,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.ratingDropHint,
                    style: theme.textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(l10n.ratingOr),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    autofocus: true,
                    onPressed: controller.pickFile,
                    icon: const Icon(Icons.folder_open),
                    label: Text(l10n.ratingPickFile),
                  ),
                  const SizedBox(height: 16),
                  Text(l10n.ratingFormatHint, textAlign: TextAlign.center),
                  if (widget.notice == RatingNotice.dropInvalid) ...[
                    const SizedBox(height: 12),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: theme.colorScheme.error,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            l10n.ratingDropInvalid,
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (latestText != null) ...[
                    const SizedBox(height: 16),
                    Text(latestText),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
