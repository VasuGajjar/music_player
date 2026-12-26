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
    this.takesRowAway = false,
  });

  final AppIcons icon;
  final String label;

  /// With [takesRowAway], the row may be gone when this is called.
  final VoidCallback onSwiped;

  /// Whether the row leaves the list. It then slides off and closes the gap
  /// before [onSwiped], instead of springing back.
  final bool takesRowAway;
}

/// A full-width row that can be pulled to the sides that have an action. Letting
/// go far enough does what that side stands for, and the row springs back.
class SwipeActions extends StatefulWidget {
  const SwipeActions({
    required this.child,
    super.key,
    this.left,
    this.right,
    this.inset,
  });

  /// What swiping to the left does.
  final SwipeAction? left;

  /// What swiping to the right does.
  final SwipeAction? right;

  /// How far from the edge the labels start. Defaults to the screen's inset.
  final double? inset;
  final Widget child;

  @override
  State<SwipeActions> createState() => _SwipeActionsState();
}

class _SwipeActionsState extends State<SwipeActions>
    with TickerProviderStateMixin {
  /// How far to pull before letting go does something.
  static const _threshold = 72.0;

  /// How far the row is from its place. Negative is to the left.
  late final AnimationController _offset;

  /// How much of the row's height is left. All of it, until it is taken away.
  late final AnimationController _height;

  @override
  void initState() {
    super.initState();
    _offset = AnimationController.unbounded(vsync: this, value: 0);
    _height = AnimationController(vsync: this, value: 1);
  }

  @override
  void dispose() {
    _offset.dispose();
    _height.dispose();
    super.dispose();
  }

  bool get _isArmed => _offset.value.abs() >= _threshold;

  /// What the row is being pulled towards.
  SwipeAction? get _action => _offset.value < 0 ? widget.left : widget.right;

  void _onUpdate(DragUpdateDetails details) {
    final wasArmed = _isArmed;
    _offset.value = (_offset.value + details.primaryDelta!).clamp(
      widget.left == null ? 0 : double.negativeInfinity,
      widget.right == null ? 0 : double.infinity,
    );
    if (_isArmed != wasArmed) unawaited(HapticFeedback.selectionClick());
  }

  void _onEnd(DragEndDetails details) {
    final action = _isArmed ? _action : null;
    if (action != null && action.takesRowAway) {
      unawaited(_takeAway(action));
      return;
    }
    action?.onSwiped();
    _springBack();
  }

  Future<void> _takeAway(SwipeAction action) async {
    const duration = Duration(milliseconds: 150);
    final away = _offset.value.sign * context.size!.width;
    try {
      await _offset
          .animateTo(away, duration: duration, curve: Curves.easeOut)
          .orCancel;
      await _height
          .animateTo(0, duration: duration, curve: Curves.easeInOut)
          .orCancel;
    } on TickerCanceled {
      // The list was rebuilt before the row was gone. The swipe still counts.
    }
    action.onSwiped();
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
      for (final action in [?widget.right, ?widget.left])
        CustomSemanticsAction(label: action.label): action.onSwiped,
    },
    child: GestureDetector(
      // It would offer screen readers to scroll the row.
      excludeFromSemantics: true,
      onHorizontalDragUpdate: _onUpdate,
      onHorizontalDragEnd: _onEnd,
      onHorizontalDragCancel: _springBack,
      child: SizeTransition(
        sizeFactor: _height,
        child: AnimatedBuilder(
          animation: _offset,
          builder: (context, child) => Stack(
            children: [
              Positioned.fill(
                child: switch (_action) {
                  final action? when _offset.value != 0 => _Reveal(
                    action: action,
                    atRight: _offset.value < 0,
                    width: _offset.value.abs(),
                    inset: widget.inset ?? context.screenInset,
                    isArmed: _isArmed,
                  ),
                  _ => const SizedBox.shrink(),
                },
              ),
              Transform.translate(
                offset: Offset(_offset.value, 0),
                child: child,
              ),
            ],
          ),
          child: widget.child,
        ),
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
    required this.inset,
    required this.isArmed,
  });

  final SwipeAction action;
  final bool atRight;
  final double width;
  final double inset;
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
                padding: EdgeInsets.symmetric(horizontal: inset),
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
