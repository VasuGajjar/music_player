import 'package:flutter/material.dart';

import '../theme/theme_context.dart';
import 'pill_button.dart';

/// Pills side by side, of which one is picked.
class ChoicePills<T> extends StatelessWidget {
  const ChoicePills({
    required this.labels,
    required this.picked,
    required this.onPicked,
    super.key,
  });

  /// What each choice is called, in order.
  final Map<T, String> labels;
  final T picked;
  final ValueChanged<T> onPicked;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final MapEntry(key: choice, value: label) in labels.entries)
        PillButton(
          label: label,
          selected: choice == picked,
          background: choice == picked ? context.colors.inverseSurface : null,
          foreground: choice == picked ? context.colors.onInverseSurface : null,
          onPressed: () => onPicked(choice),
        ),
    ],
  );
}
