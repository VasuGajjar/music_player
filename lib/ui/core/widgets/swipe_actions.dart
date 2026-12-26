import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../theme/theme_context.dart';
import 'app_icon.dart';
import 'screen_scroll_view.dart';

/// Something a swipe does. [label] shows behind the row, and is what screen
/// readers offer instead of the swipe.
class SwipeAction {
  const SwipeAction({
    required this.icon,
    required this.label,
    required this.onSwiped,
  });

  final AppIcons icon;
  final String label;
  final VoidCallback onSwiped;
}

/// A full-width row that can be pulled to either side. Letting go far enough
/// does what that side stands for, and the row always springs back.
class SwipeActions extends StatefulWidget {
  const SwipeActions({
    required this.left,
    required this.right,
    required this.child,
    super.key,
  });

  /// What swiping to the left does.
  final SwipeAction left;

  /// What swiping to the right does.
  final SwipeAction right;
  final Widget child;

  @override
  State<SwipeActions> createState() => _SwipeActionsState();
}

class _SwipeActionsState extends State<SwipeActions>
    with SingleTickerProviderStateMixin {
  /// How far to pull before letting go does something.
  static const _threshold = 72.0;

  /// How far the row is from its place. Negative is to the left.
  late final AnimationController _offset;

  @override
  void initState() {
    super.initState();
    _offset = AnimationController.unbounded(vsync: this, value: 0);
  }

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  bool get _isArmed => _offset.value.abs() >= _threshold;

  void _onUpdate(DragUpdateDetails details) {
    final wasArmed = _isArmed;
    _offset.value += details.primaryDelta!;
    if (_isArmed != wasArmed) unawaited(HapticFeedback.selectionClick());
  }

  void _onEnd(DragEndDetails details) {
    if (_isArmed) (_offset.value < 0 ? widget.left : widget.right).onSwiped();
    _springBack();
  }

  void _springBack() => unawaited(
    _offset.animateTo(
      0,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
    ),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    customSemanticsActions: {
      for (final action in [widget.right, widget.left])
        CustomSemanticsAction(label: action.label): action.onSwiped,
    },
    child: GestureDetector(
      // It would offer screen readers to scroll the row.
      excludeFromSemantics: true,
      onHorizontalDragUpdate: _onUpdate,
      onHorizontalDragEnd: _onEnd,
      onHorizontalDragCancel: _springBack,
      child: AnimatedBuilder(
        animation: _offset,
        builder: (context, child) => Stack(
          children: [
            Positioned.fill(
              child: _offset.value == 0
                  ? const SizedBox.shrink()
                  : _Reveal(
                      action: _offset.value < 0 ? widget.left : widget.right,
                      atRight: _offset.value < 0,
                      width: _offset.value.abs(),
                      isArmed: _isArmed,
                    ),
            ),
            Transform.translate(offset: Offset(_offset.value, 0), child: child),
          ],
        ),
        child: widget.child,
      ),
    ),
  );
}

/// The space a pulled row leaves open, with what letting go would do. It
/// lights up once that is far enough.
class _Reveal extends StatelessWidget {
  const _Reveal({
    required this.action,
    required this.atRight,
    required this.width,
    required this.isArmed,
  });

  final SwipeAction action;
  final bool atRight;
  final double width;
  final bool isArmed;

  @override
  Widget build(BuildContext context) {
    final color = isArmed
        ? context.colors.onPrimary
        : context.colors.onSurfaceVariant;
    final alignment = atRight ? Alignment.centerRight : Alignment.centerLeft;
    return Align(
      alignment: alignment,
      child: SizedBox(
        width: width,
        height: double.infinity,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          color: isArmed
              ? context.colors.primary
              : context.colors.surfaceContainer,
          child: ClipRect(
            child: OverflowBox(
              alignment: alignment,
              maxWidth: double.infinity,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: context.screenInset),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 10,
                  // The icon is at the edge, so it comes into view first.
                  textDirection: atRight
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  children: [
                    AppIcon(action.icon, size: 22, color: color),
                    Text(
                      action.label,
                      style: context.text.titleSmall!.copyWith(color: color),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
