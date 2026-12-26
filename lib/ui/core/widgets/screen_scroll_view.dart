import 'dart:math';

import 'package:flutter/material.dart';

const _maxContentWidth = 600.0;
const _minInset = 20.0;

extension ScreenInset on BuildContext {
  /// The space on either side of a screen's content: 20 px on phones, more on
  /// wide screens so lines don't stretch.
  double get screenInset =>
      max(_minInset, (MediaQuery.widthOf(this) - _maxContentWidth) / 2);
}

/// The scrolling body of a tab. Children span the full width, so that shelves
/// can run off the edge; wrap the rest in a [ScreenSection].
class ScreenScrollView extends StatelessWidget {
  const ScreenScrollView({required this.slivers, super.key});

  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        const SliverPadding(padding: EdgeInsets.only(top: 16)),
        ...slivers,
        const SliverPadding(padding: EdgeInsets.only(top: 24)),
      ],
    ),
  );
}

/// A block inside a [ScreenScrollView], inset from the sides.
class ScreenSection extends StatelessWidget {
  const ScreenSection({required this.child, super.key, this.bottom = 0});

  final Widget child;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final inset = context.screenInset;
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(inset, 0, inset, bottom),
      sliver: SliverToBoxAdapter(child: child),
    );
  }
}
