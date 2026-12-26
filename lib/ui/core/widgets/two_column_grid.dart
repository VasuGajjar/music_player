import 'package:flutter/widgets.dart';

/// Lays [children] out in two equal columns. Rows grow with their content, so
/// large text never clips.
class TwoColumnGrid extends StatelessWidget {
  const TwoColumnGrid({required this.children, required this.gap, super.key});

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) => Column(
    spacing: gap,
    children: [
      for (var i = 0; i < children.length; i += 2)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: gap,
            children: [
              Expanded(child: children[i]),
              Expanded(
                child: i + 1 < children.length
                    ? children[i + 1]
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
    ],
  );
}
