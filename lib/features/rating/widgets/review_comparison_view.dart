import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rating_core/rating_core.dart';

import '../../../app/failure_l10n.dart';
import '../../../app/providers.dart';
import '../../../application/review/review_session.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_pill.dart';
import '../rating_controller.dart';
import '../rating_state.dart';
import 'control_summary.dart';
import 'review_dialogs.dart';

/// "Sürətli yoxlama" for a ready day (DESIGN.md Step 9): the original file
/// on the left, the final file on the right, one difference at a time on
/// the centre guide. Every decision goes through [RatingController], which
/// audit-logs it first. Buttons sit in [ExcludeFocus] so the keys always
/// reach the screen.
final class ReviewComparisonView extends ConsumerStatefulWidget {
  /// Creates a [ReviewComparisonView].
  const ReviewComparisonView({required this.state, super.key});

  /// The ready day with its review session.
  final RatingChecked state;

  /// Key of the focus node that receives the review keys.
  static const Key screenKey = ValueKey('review-screen');

  /// Key of the left pane's list.
  static const Key leftListKey = ValueKey('review-left-list');

  /// Key of the right pane's list.
  static const Key rightListKey = ValueKey('review-right-list');

  /// Key of the F2 edit field.
  static const Key editFieldKey = ValueKey('review-edit-field');

  /// Key of the gutter arrow.
  static const Key arrowKey = ValueKey('review-arrow');

  @override
  ConsumerState<ReviewComparisonView> createState() =>
      _ReviewComparisonViewState();
}

final class _ReviewComparisonViewState
    extends ConsumerState<ReviewComparisonView> {
  final FocusNode _screen = FocusNode(debugLabel: 'review-screen');
  final ScrollController _left = ScrollController();
  final ScrollController _right = ScrollController();
  final TextEditingController _editText = TextEditingController();
  final FocusNode _editFocus = FocusNode(debugLabel: 'review-edit');
  int? _editing;
  bool _dialogOpen = false;

  ReviewSession get _session => widget.state.review!;

  @override
  void initState() {
    super.initState();
    _editFocus.addListener(() {
      if (!_editFocus.hasFocus && _editing != null) _saveEdit();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _align(jump: true));
  }

  @override
  void didUpdateWidget(ReviewComparisonView old) {
    super.didUpdateWidget(old);
    if (old.state.review?.current != _session.current) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _align());
    }
  }

  @override
  void dispose() {
    _screen.dispose();
    _left.dispose();
    _right.dispose();
    _editText.dispose();
    _editFocus.dispose();
    super.dispose();
  }

  RatingController get _controller =>
      ref.read(ratingControllerProvider.notifier);

  /// Puts the current row's two sides on the centre guide (250 ms
  /// ease-out, or at once when the system turns animations off).
  void _align({bool jump = false}) {
    if (!mounted) return;
    final c = _session.current;
    if (c == null) return;
    final instant = jump || MediaQuery.disableAnimationsOf(context);
    void go(ScrollController controller, int index) {
      if (!controller.hasClients) return;
      final position = controller.position;
      final target =
          (index * AppSizes.gridRowHeight + AppSizes.gridRowHeight / 2).clamp(
            position.minScrollExtent,
            position.maxScrollExtent,
          );
      if (instant) {
        controller.jumpTo(target);
      } else {
        controller.animateTo(
          target,
          duration: AppDurations.reviewAlign,
          curve: Curves.easeOut,
        );
      }
    }

    go(_left, _session.leftAnchor(c));
    go(_right, c);
  }

  Future<void> _approve({required bool group}) async {
    final next = group
        ? await _controller.reviewApproveGroup()
        : await _controller.reviewApproveCurrent();
    if (next == ReviewNext.askAllow) await _askAllow();
  }

  Future<void> _askAllow() async {
    final c = _session.current;
    if (c == null || _dialogOpen) return;
    final money = ref.read(moneyFormatterProvider);
    final row = _session.model.right[c];
    final shown = _session.shown(c);
    final diff = Money.fromMinorUnits(
      (shown.minorUnits - row.expected.minorUnits).abs(),
    );
    _dialogOpen = true;
    final yes = await askAllowRed(
      context,
      name: row.displayName,
      expected: money.format(row.expected),
      shown: money.format(shown),
      diff: money.format(diff),
    );
    _dialogOpen = false;
    if (yes) await _controller.reviewAllowRed();
    _screen.requestFocus();
  }

  Future<void> _finish() async {
    final s = _session;
    if (!s.canFinish || s.finished || _dialogOpen) return;
    final output = widget.state.output;
    if (output.file == null || output.approving) return;
    if (widget.state.checked.needsCorrection) return;
    final money = ref.read(moneyFormatterProvider);
    final l10n = AppLocalizations.of(context);
    _dialogOpen = true;
    final yes = await askFinish(
      context,
      allowedLines: [
        for (final i in s.queue)
          if (s.allowedRed.contains(i))
            l10n.dialogFinishLine(
              s.model.right[i].displayName,
              money.format(s.model.right[i].expected),
              money.format(s.shown(i)),
            ),
      ],
      summary: ControlSummary(checked: widget.state.checked, session: s),
    );
    _dialogOpen = false;
    if (!yes) {
      _screen.requestFocus();
      return;
    }
    await _controller.reviewFinish();
  }

  void _startEdit(int index) {
    if (_session.finished) return;
    _controller.reviewSelect(index);
    setState(() {
      _editing = index;
      // Dot decimal, no grouping (`2010.00`): parseEditedTotal reads it.
      _editText.text = _session.shown(index).toCanonicalString();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _editFocus.requestFocus();
      _editText.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _editText.text.length,
      );
    });
  }

  Future<void> _saveEdit() async {
    final index = _editing;
    if (index == null) return;
    final value = parseEditedTotal(_editText.text);
    setState(() => _editing = null);
    _screen.requestFocus();
    if (value != null) await _controller.reviewEditTotal(index, value);
  }

  void _cancelEdit() {
    setState(() => _editing = null);
    _screen.requestFocus();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (_editing != null || _dialogOpen) return KeyEventResult.ignored;
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final ctrl = HardwareKeyboard.instance.isControlPressed;
    final repeat = event is KeyRepeatEvent;
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      // A held Enter approves one row only.
      if (!repeat) _approve(group: ctrl);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      _controller.reviewMove(-1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      _controller.reviewMove(1);
      return KeyEventResult.handled;
    }
    if (repeat) return KeyEventResult.ignored;
    if (key == LogicalKeyboardKey.f2) {
      final c = _session.current;
      if (c != null) _startEdit(c);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyZ && ctrl) {
      _controller.reviewUndo();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space) {
      _align();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = _session;
    return Focus(
      key: ReviewComparisonView.screenKey,
      focusNode: _screen,
      autofocus: true,
      onKeyEvent: _onKey,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const fixed =
              AppSizes.reviewBarHeight +
              AppSizes.reviewToolbarHeight +
              _BottomBar.height;
          const paneChrome =
              AppSizes.reviewPaneHead + 2 * AppSizes.reviewPaneBar;
          final paneHeight = math.max(
            AppSizes.reviewViewportMin + paneChrome,
            constraints.maxHeight - fixed,
          );
          final viewport = paneHeight - paneChrome;
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _TopBar(
                  session: s,
                  runDate: widget.state.checked.ranking.runDate,
                  onApproveAll: _controller.reviewApproveAll,
                ),
                _Toolbar(
                  session: s,
                  onUp: () => _controller.reviewMove(-1),
                  onDown: () => _controller.reviewMove(1),
                  onApprove: () => _approve(group: false),
                  onApproveGroup: () => _approve(group: true),
                  onRevoke: _controller.reviewRevokeAllowance,
                ),
                SizedBox(
                  height: paneHeight,
                  child: _Panes(
                    state: widget.state,
                    viewport: viewport,
                    left: _left,
                    right: _right,
                    editing: _editing,
                    editText: _editText,
                    editFocus: _editFocus,
                    onSelect: _controller.reviewSelect,
                    onStartEdit: _startEdit,
                    onSaveEdit: _saveEdit,
                    onCancelEdit: _cancelEdit,
                  ),
                ),
                _BottomBar(
                  session: s,
                  output: widget.state.output,
                  onFinish: _finish,
                  l10n: l10n,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Row A: back, heading, progress, allowed count, "Hamısını təsdiqlə".
final class _TopBar extends ConsumerWidget {
  const _TopBar({
    required this.session,
    required this.runDate,
    required this.onApproveAll,
  });

  final ReviewSession session;
  final LocalDate? runDate;
  final VoidCallback onApproveAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final total = session.initialQueueLength;
    final pending = session.pendingWarnCount;
    return SizedBox(
      height: AppSizes.reviewBarHeight,
      child: Row(
        spacing: AppSpacing.s12,
        children: [
          ExcludeFocus(
            child: TextButton.icon(
              onPressed: () => ref
                  .read(ratingControllerProvider.notifier)
                  .setReviewOpen(false),
              icon: const Icon(
                AppIcons.back,
                size: AppSizes.iconBack,
                color: AppColors.primary,
              ),
              label: Text(l10n.reviewBack, style: AppText.reviewBar),
            ),
          ),
          Expanded(
            child: Text(
              l10n.reviewHeading(runDate?.toIsoString() ?? ''),
              style: AppText.reviewBar,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Row(
            spacing: AppSpacing.s8,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(
                  AppSizes.reviewProgressRadius,
                ),
                child: SizedBox.fromSize(
                  size: AppSizes.reviewProgress,
                  child: LinearProgressIndicator(
                    value: total == 0 ? 1 : session.progressDone / total,
                    backgroundColor: AppColors.progressTrack,
                    color: AppColors.primary,
                  ),
                ),
              ),
              Text(
                l10n.reviewProgress(session.progressDone, total),
                style: AppText.muted12,
              ),
            ],
          ),
          if (session.allowedRed.isNotEmpty)
            AppPill(
              key: const ValueKey('review-allowed-pill'),
              label: l10n.reviewAllowedPill(session.allowedRed.length),
              variant: AppPillVariant.err,
              icon: AppIcons.xcircle,
            ),
          ExcludeFocus(
            child: AppButton(
              label: l10n.reviewApproveAll(pending),
              variant: AppButtonVariant.outlinedStrong,
              onPressed: pending == 0 || session.finished ? null : onApproveAll,
            ),
          ),
        ],
      ),
    );
  }
}

/// The orange or red reason of row [i], as text.
String reviewReason(AppLocalizations l10n, ReviewSession s, int i) =>
    switch (s.kind(i)) {
      ReviewKind.red => l10n.reasonRed,
      ReviewKind.allowedRed => l10n.reasonAllowedRed,
      _ => switch (s.model.right[i].reason) {
        ReviewReason.noSales => l10n.reasonNoSales,
        ReviewReason.otherDate => l10n.reasonOtherDate,
        null => '',
      },
    };

/// Row B: position and reason, up / down, approve, group approve, revoke.
final class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.session,
    required this.onUp,
    required this.onDown,
    required this.onApprove,
    required this.onApproveGroup,
    required this.onRevoke,
  });

  final ReviewSession session;
  final VoidCallback onUp;
  final VoidCallback onDown;
  final VoidCallback onApprove;
  final VoidCallback onApproveGroup;
  final VoidCallback onRevoke;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = session;
    final c = s.current;
    final kind = c == null ? ReviewKind.ok : s.kind(c);
    final red = kind == ReviewKind.red;
    final locked = s.finished;
    return SizedBox(
      height: AppSizes.reviewToolbarHeight,
      child: Row(
        spacing: AppSpacing.s8,
        children: [
          Expanded(
            child: s.queue.isEmpty || c == null
                ? Text(l10n.reviewNoDiff, style: AppText.reviewToolbar)
                : Text.rich(
                    key: const ValueKey('review-toolbar-text'),
                    TextSpan(
                      style: AppText.reviewToolbar,
                      children: [
                        TextSpan(text: l10n.reviewDiff),
                        TextSpan(
                          text: l10n.reviewPosition(s.position, s.queue.length),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        TextSpan(text: ' · ${reviewReason(l10n, s, c)}'),
                      ],
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
          ),
          ExcludeFocus(
            child: _IconButton(
              icon: AppIcons.up,
              tooltip: l10n.reviewPrevious,
              onPressed: onUp,
            ),
          ),
          ExcludeFocus(
            child: _IconButton(
              icon: AppIcons.down,
              tooltip: l10n.reviewNext,
              onPressed: onDown,
            ),
          ),
          ExcludeFocus(
            child: AppButton(
              key: const ValueKey('review-approve'),
              label: red ? l10n.reviewAllow : l10n.reviewApprove,
              trailingIcon: AppIcons.enter,
              variant: red
                  ? AppButtonVariant.outlinedDanger
                  : AppButtonVariant.outlined,
              onPressed: c == null || locked ? null : onApprove,
            ),
          ),
          ExcludeFocus(
            child: AppButton(
              key: const ValueKey('review-approve-group'),
              label: l10n.reviewApproveGroup,
              trailingIcon: AppIcons.enter,
              variant: AppButtonVariant.outlined,
              onPressed:
                  locked ||
                      c == null ||
                      kind == ReviewKind.red ||
                      kind == ReviewKind.ok ||
                      kind == ReviewKind.allowedRed
                  ? null
                  : onApproveGroup,
            ),
          ),
          if (kind == ReviewKind.allowedRed && !locked)
            ExcludeFocus(
              child: TextButton(
                key: const ValueKey('review-revoke'),
                onPressed: onRevoke,
                child: Text(
                  l10n.reviewRevoke,
                  style: AppText.muted12.copyWith(
                    color: AppColors.errText,
                    decoration: TextDecoration.underline,
                    decorationColor: AppColors.errText,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

final class _IconButton extends StatelessWidget {
  const _IconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: AppSizes.reviewIconButton,
    child: IconButton(
      padding: EdgeInsets.zero,
      iconSize: AppSizes.icon,
      color: AppColors.primary,
      tooltip: tooltip,
      icon: Icon(icon),
      onPressed: onPressed,
    ),
  );
}

/// Row C: both panes, the gutter and the centre guide.
final class _Panes extends ConsumerWidget {
  const _Panes({
    required this.state,
    required this.viewport,
    required this.left,
    required this.right,
    required this.editing,
    required this.editText,
    required this.editFocus,
    required this.onSelect,
    required this.onStartEdit,
    required this.onSaveEdit,
    required this.onCancelEdit,
  });

  final RatingChecked state;
  final double viewport;
  final ScrollController left;
  final ScrollController right;
  final int? editing;
  final TextEditingController editText;
  final FocusNode editFocus;
  final ValueChanged<int> onSelect;
  final ValueChanged<int> onStartEdit;
  final VoidCallback onSaveEdit;
  final VoidCallback onCancelEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final money = ref.watch(moneyFormatterProvider);
    final s = state.review!;
    final model = s.model;
    final partnerOf = <int, int>{
      for (var r = 0; r < model.right.length; r++)
        for (final l in model.right[r].leftRows) l: r,
    };
    final hidden =
        state.checked.context.reading.day.structuralFlags.hiddenColumns.length;
    final guideY =
        AppSizes.reviewPaneHead + AppSizes.reviewPaneBar + viewport / 2;
    final shownTotal = s.shownTotal;
    final expectedTotal = model.expectedTotal;

    final leftPane = _Pane(
      head: _PaneHead(
        name: state.fileName,
        tags: [
          _Tag(
            label: l10n.reviewTagOriginal,
            icon: AppIcons.lock,
            background: AppColors.disabledBg,
            foreground: AppColors.muted,
          ),
          if (hidden > 0)
            _Tag(
              label: l10n.previewHidden(hidden),
              background: AppColors.chipBlue,
              foreground: AppColors.primary,
            ),
        ],
      ),
      columns: [
        _Col(l10n.columnDate, width: AppSizes.reviewLeftDate),
        _Col(l10n.columnEmployeeName),
        _Col(l10n.columnAmount, width: AppSizes.reviewLeftAmount, end: true),
        _Col(l10n.columnStatus, width: AppSizes.reviewLeftStatus),
      ],
      list: ListView.builder(
        key: ReviewComparisonView.leftListKey,
        controller: left,
        padding: EdgeInsets.symmetric(vertical: viewport / 2),
        itemExtent: AppSizes.gridRowHeight,
        itemCount: model.left.length,
        itemBuilder: (context, i) {
          final row = model.left[i].row;
          final partner = partnerOf[i];
          final look = partner == null
              ? _RowLook.plain
              : _RowLook.of(s, partner);
          return _RowBox(
            look: look,
            cells: [
              _Cell(
                row.date?.toIsoString() ?? row.rawDateText ?? '',
                width: AppSizes.reviewLeftDate,
              ),
              _Cell(row.employeeName ?? ''),
              _Cell(
                switch (row.amount) {
                  final a? => money.format(a),
                  null => row.rawAmountText ?? '',
                },
                width: AppSizes.reviewLeftAmount,
                end: true,
                amount: true,
              ),
              _Cell(row.status ?? '', width: AppSizes.reviewLeftStatus),
            ],
          );
        },
      ),
      footer: _Footer(
        label: l10n.reviewFooterExpected,
        value: money.format(expectedTotal),
      ),
    );

    final rightPane = _Pane(
      head: _PaneHead(
        name: l10n.resultFileName(state.outputBaseName),
        tags: [
          _Tag(
            label: l10n.reviewTagFinal,
            icon: AppIcons.pen,
            background: AppColors.chipBlue,
            foreground: AppColors.primary,
          ),
        ],
      ),
      columns: [
        _Col(l10n.reviewColRank, width: AppSizes.reviewRightRank),
        _Col(l10n.columnEmployeeName),
        _Col(l10n.reviewColTotal, width: AppSizes.reviewRightTotal, end: true),
      ],
      list: ListView.builder(
        key: ReviewComparisonView.rightListKey,
        controller: right,
        padding: EdgeInsets.symmetric(vertical: viewport / 2),
        itemExtent: AppSizes.gridRowHeight,
        itemCount: model.right.length,
        itemBuilder: (context, i) {
          final row = model.right[i];
          final look = _RowLook.of(s, i);
          return GestureDetector(
            key: ValueKey('review-right-$i'),
            onTap: () => onSelect(i),
            child: _RowBox(
              look: look,
              cells: [
                _Cell('${s.rank(i)}', width: AppSizes.reviewRightRank),
                _Cell(
                  row.displayName,
                  trailing: look.allowed
                      ? Container(
                          margin: const EdgeInsets.only(left: AppSpacing.s4),
                          padding: AppSizes.reviewAllowedPill,
                          decoration: BoxDecoration(
                            color: AppColors.errText,
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                          child: Text(
                            l10n.reviewAllowedRowPill,
                            style: AppText.allowedPill,
                          ),
                        )
                      : null,
                ),
                if (editing == i)
                  _EditCell(
                    controller: editText,
                    focus: editFocus,
                    onSave: onSaveEdit,
                    onCancel: onCancelEdit,
                  )
                else
                  GestureDetector(
                    key: ValueKey('review-total-$i'),
                    onDoubleTap: () => onStartEdit(i),
                    child: _Cell(
                      money.format(s.shown(i)),
                      width: AppSizes.reviewRightTotal,
                      end: true,
                      amount: true,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
      footer: _Footer(
        label: l10n.reviewFooterShown,
        value: money.format(shownTotal),
        valueColor: shownTotal == expectedTotal ? null : AppColors.errText,
        valueKey: const ValueKey('review-shown-total'),
      ),
    );

    return Stack(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: leftPane),
            SizedBox(
              width: AppSizes.reviewGutter,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: guideY - AppSizes.reviewArrow.height / 2,
                    child: _Gutter(session: s),
                  ),
                ],
              ),
            ),
            Expanded(child: rightPane),
          ],
        ),
        Positioned(
          left: 0,
          right: 0,
          top: guideY,
          height: 1,
          child: const IgnorePointer(
            child: ColoredBox(
              key: ValueKey('review-guide'),
              color: AppColors.guideLine,
            ),
          ),
        ),
      ],
    );
  }
}

/// Colours of one row (DESIGN.md Step 9 table).
final class _RowLook {
  const _RowLook({
    required this.background,
    this.text = AppColors.gridText,
    this.bold = false,
    this.amountRed = false,
    this.allowed = false,
  });

  static const _RowLook plain = _RowLook(background: AppColors.white);

  factory _RowLook.of(ReviewSession s, int i) {
    final current = s.current == i;
    return switch (s.kind(i)) {
      ReviewKind.ok => _RowLook(
        background: current ? AppColors.okCurrent : AppColors.okRow,
        bold: current,
      ),
      ReviewKind.warn => _RowLook(
        background: current ? AppColors.warnCurrent : AppColors.warnRow,
        bold: current,
      ),
      ReviewKind.red => _RowLook(
        background: current ? AppColors.errCurrent : AppColors.errRow,
        bold: current,
        amountRed: true,
      ),
      ReviewKind.allowedRed => _RowLook(
        background: current ? AppColors.errCurrent : AppColors.errRow,
        bold: current,
        amountRed: true,
        allowed: true,
      ),
      ReviewKind.done => _RowLook(
        background: current ? AppColors.doneCurrent : AppColors.doneRow,
        text: AppColors.doneText,
        bold: current,
      ),
    };
  }

  final Color background;
  final Color text;
  final bool bold;
  final bool amountRed;
  final bool allowed;
}

final class _RowBox extends StatelessWidget {
  const _RowBox({required this.look, required this.cells});

  final _RowLook look;
  final List<Widget> cells;

  @override
  Widget build(BuildContext context) => _LookScope(
    look: look,
    child: Container(
      foregroundDecoration: look.allowed
          ? BoxDecoration(
              border: Border.all(
                color: AppColors.errText,
                width: AppSizes.reviewAllowedBorder,
              ),
            )
          : null,
      decoration: BoxDecoration(
        color: look.background,
        border: const Border(bottom: BorderSide(color: AppColors.gridLine)),
      ),
      child: Row(children: cells),
    ),
  );
}

final class _LookScope extends InheritedWidget {
  const _LookScope({required this.look, required super.child});

  final _RowLook look;

  static _RowLook of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_LookScope>()!.look;

  @override
  bool updateShouldNotify(_LookScope old) => old.look != look;
}

final class _Cell extends StatelessWidget {
  const _Cell(
    this.text, {
    this.width,
    this.end = false,
    this.amount = false,
    this.trailing,
  });

  final String text;
  final double? width;
  final bool end;
  final bool amount;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final look = _LookScope.of(context);
    final red = amount && look.amountRed;
    final style = AppText.gridCell.copyWith(
      color: look.text,
      fontWeight: look.bold || red ? FontWeight.bold : FontWeight.normal,
    );
    Widget label = Text(
      text,
      style: style,
      overflow: TextOverflow.ellipsis,
      maxLines: 1,
      textAlign: end ? TextAlign.end : TextAlign.start,
    );
    if (trailing != null) {
      label = Row(
        children: [
          Flexible(child: label),
          trailing!,
        ],
      );
    }
    final cell = Container(
      color: red ? AppColors.errCell : null,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
      alignment: end ? Alignment.centerRight : Alignment.centerLeft,
      child: label,
    );
    return width == null
        ? Expanded(child: cell)
        : SizedBox(width: width, child: cell);
  }
}

/// The F2 field: right-aligned, 21 px, 2 px primary border. Enter or
/// losing focus saves; Esc cancels.
final class _EditCell extends StatelessWidget {
  const _EditCell({
    required this.controller,
    required this.focus,
    required this.onSave,
    required this.onCancel,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final VoidCallback onSave;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: AppSizes.reviewRightTotal,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
      child: Center(
        child: SizedBox(
          height: AppSizes.editFieldHeight,
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): onCancel,
            },
            child: TextField(
              key: ReviewComparisonView.editFieldKey,
              controller: controller,
              focusNode: focus,
              textAlign: TextAlign.end,
              style: AppText.gridCell,
              onSubmitted: (_) => onSave(),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(horizontal: AppSpacing.s4),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(
                    color: AppColors.primary,
                    width: AppSizes.editFieldBorder,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(
                    color: AppColors.primary,
                    width: AppSizes.editFieldBorder,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

final class _Col {
  const _Col(this.label, {this.width, this.end = false});

  final String label;
  final double? width;
  final bool end;
}

final class _Pane extends StatelessWidget {
  const _Pane({
    required this.head,
    required this.columns,
    required this.list,
    required this.footer,
  });

  final Widget head;
  final List<_Col> columns;
  final Widget list;
  final Widget footer;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AppColors.white,
      border: Border.all(color: AppColors.paneBorder),
      borderRadius: BorderRadius.circular(AppSizes.reviewPaneRadius),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: AppSizes.reviewPaneHead, child: head),
        Container(
          height: AppSizes.reviewPaneBar,
          color: AppColors.primary,
          child: Row(
            children: [
              for (final c in columns)
                _sized(
                  c.width,
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s8,
                    ),
                    alignment: c.end
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Text(
                      c.label,
                      style: AppText.gridHeader,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(child: list),
        footer,
      ],
    ),
  );

  static Widget _sized(double? width, Widget child) => width == null
      ? Expanded(child: child)
      : SizedBox(width: width, child: child);
}

final class _PaneHead extends StatelessWidget {
  const _PaneHead({required this.name, required this.tags});

  final String name;
  final List<Widget> tags;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
    child: Row(
      spacing: AppSpacing.s8,
      children: [
        const Icon(
          AppIcons.file,
          size: AppSizes.icon,
          color: AppColors.primary,
        ),
        Expanded(
          child: Text(
            name,
            style: AppText.reviewBold12.copyWith(color: AppColors.primary2),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        ...tags,
      ],
    ),
  );
}

final class _Tag extends StatelessWidget {
  const _Tag({
    required this.label,
    required this.background,
    required this.foreground,
    this.icon,
  });

  final String label;
  final IconData? icon;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    height: AppSizes.pillHeight,
    padding: AppSizes.reviewTag,
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(AppRadii.pill),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.s4,
      children: [
        if (icon != null)
          Icon(icon, size: AppSizes.pillIcon, color: foreground),
        Text(label, style: AppText.reviewTag.copyWith(color: foreground)),
      ],
    ),
  );
}

final class _Footer extends StatelessWidget {
  const _Footer({
    required this.label,
    required this.value,
    this.valueColor,
    this.valueKey,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) => Container(
    height: AppSizes.reviewPaneBar,
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
    decoration: const BoxDecoration(
      color: AppColors.footerBg,
      border: Border(top: BorderSide(color: AppColors.footerBorder)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppText.reviewBold12,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Text(
          value,
          key: valueKey,
          style: AppText.reviewBold12.copyWith(color: valueColor),
        ),
      ],
    ),
  );
}

/// The arrow and the reason label between the panes; nothing on an ok row.
final class _Gutter extends StatelessWidget {
  const _Gutter({required this.session});

  final ReviewSession session;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = session.current;
    if (c == null) return const SizedBox.shrink();
    final kind = session.kind(c);
    final color = switch (kind) {
      ReviewKind.ok => null,
      ReviewKind.red || ReviewKind.allowedRed => AppColors.errText,
      ReviewKind.warn => AppColors.warnText,
      ReviewKind.done => AppColors.okText,
    };
    if (color == null) return const SizedBox.shrink();
    final noLeft = session.model.right[c].leftRows.isEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(
          key: ReviewComparisonView.arrowKey,
          size: AppSizes.reviewArrow,
          painter: ReviewArrowPainter(color: color, noLeft: noLeft),
        ),
        Container(
          padding: AppSizes.reviewGutterLabel,
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadii.button),
          ),
          child: Text(
            [
              reviewReason(l10n, session, c),
              if (noLeft) l10n.reviewNotInOriginal,
            ].join('\n'),
            textAlign: TextAlign.center,
            style: AppText.reviewTag.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

/// The two-sided arrow (100 × 24, stroke 2, round caps). Without original
/// rows the left head is a circle with a slash ("∅").
final class ReviewArrowPainter extends CustomPainter {
  /// Creates a [ReviewArrowPainter].
  const ReviewArrowPainter({required this.color, required this.noLeft});

  /// Stroke colour.
  final Color color;

  /// Whether the row has no original rows.
  final bool noLeft;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = AppSizes.reviewArrowStroke
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    const y = ArrowGeometry.y;
    const x0 = ArrowGeometry.start;
    const x1 = ArrowGeometry.end;
    final d = AppSizes.reviewArrowHead / math.sqrt2;
    canvas.drawLine(
      Offset(noLeft ? ArrowGeometry.noLeftStart : x0, y),
      const Offset(x1, y),
      paint,
    );
    canvas
      ..drawLine(const Offset(x1, y), Offset(x1 - d, y - d), paint)
      ..drawLine(const Offset(x1, y), Offset(x1 - d, y + d), paint);
    if (noLeft) {
      canvas
        ..drawCircle(
          ArrowGeometry.circleCentre,
          ArrowGeometry.circleRadius,
          paint,
        )
        ..drawLine(ArrowGeometry.slashFrom, ArrowGeometry.slashTo, paint);
    } else {
      canvas
        ..drawLine(const Offset(x0, y), Offset(x0 + d, y - d), paint)
        ..drawLine(const Offset(x0, y), Offset(x0 + d, y + d), paint);
    }
  }

  @override
  bool shouldRepaint(ReviewArrowPainter old) =>
      old.color != color || old.noLeft != noLeft;
}

/// Row D: key hints, the status text and "Bitir".
final class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.session,
    required this.output,
    required this.onFinish,
    required this.l10n,
  });

  /// Border + top padding + "Bitir".
  static const double height =
      1 + AppSizes.reviewBottomTop + AppSizes.finishHeight;

  final ReviewSession session;
  final OutputState output;
  final VoidCallback onFinish;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final s = session;
    final failure = output.approvalFailure;
    final writeFailure = output.writeFailure;
    final (status, color) = output.approving
        ? (l10n.reviewApproving, AppColors.muted)
        : failure != null
        ? (failureMessage(l10n, failure), AppColors.errText)
        : s.unresolvedRedCount > 0
        ? (l10n.reviewStatusRed(s.unresolvedRedCount), AppColors.errText)
        : s.unresolvedWarnCount > 0
        ? (l10n.reviewStatusWarn(s.unresolvedWarnCount), AppColors.muted)
        : writeFailure != null
        ? (
            l10n.resultFileWriteFailed(failureMessage(l10n, writeFailure)),
            AppColors.errText,
          )
        : output.writing
        ? (l10n.resultFileWriting, AppColors.muted)
        : s.allowedRed.isNotEmpty
        ? (l10n.reviewStatusAllowed(s.allowedRed.length), AppColors.errText)
        : (l10n.reviewStatusDone, AppColors.muted);
    // The draft file must exist; locked while the approval runs.
    final enabled =
        s.canFinish && !s.finished && output.file != null && !output.approving;
    return Container(
      height: height,
      padding: const EdgeInsets.only(top: AppSizes.reviewBottomTop),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.footerBorder)),
      ),
      child: Row(
        spacing: AppSpacing.s16,
        children: [
          Flexible(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                spacing: AppSpacing.s16,
                children: [
                  _Hint(l10n.reviewKeyEnter, l10n.reviewKeyEnterHint),
                  _Hint(l10n.reviewKeyCtrlEnter, l10n.reviewKeyCtrlEnterHint),
                  _Hint(l10n.reviewKeyArrows, l10n.reviewKeyArrowsHint),
                  _Hint(l10n.reviewKeyF2, l10n.reviewKeyF2Hint),
                  _Hint(l10n.reviewKeyUndo, l10n.reviewKeyUndoHint),
                  _Hint(l10n.reviewKeySpace, l10n.reviewKeySpaceHint),
                ],
              ),
            ),
          ),
          // A long reason (a failed approval) wraps to two lines and is
          // cut; the toast shows it in full.
          Flexible(
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                status,
                key: const ValueKey('review-status'),
                style: AppText.reviewBold12.copyWith(color: color),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
              ),
            ),
          ),
          ExcludeFocus(
            child: AppButton(
              key: const ValueKey('review-finish'),
              label: l10n.reviewFinish,
              icon: enabled ? null : AppIcons.lock,
              height: AppSizes.finishHeight,
              paddingH: AppSizes.finishPadH,
              onPressed: enabled ? onFinish : null,
            ),
          ),
        ],
      ),
    );
  }
}

final class _Hint extends StatelessWidget {
  const _Hint(this.key0, this.label);

  final String key0;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    spacing: AppSpacing.s4,
    children: [
      Container(
        padding: AppSizes.kbdPadding,
        decoration: BoxDecoration(
          color: AppColors.zebra,
          border: Border.all(color: AppColors.inputBorder),
          borderRadius: BorderRadius.circular(AppRadii.button),
        ),
        child: Text(key0, style: AppText.kbd),
      ),
      Text(label, style: AppText.reviewToolbar),
    ],
  );
}
