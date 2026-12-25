import 'package:flutter/material.dart';

import '../theme/theme_context.dart';

/// A switch with its name and a line about what it does. The whole row flips
/// it.
class SettingSwitch extends StatelessWidget {
  const SettingSwitch({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    super.key,
  });

  /// How much taller the switch's touch area makes the row than its text.
  /// Take it off the gap to the next row.
  static const touchPadding = 8.0;

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      // The switch already tells screen readers how to flip it.
      excludeFromSemantics: true,
      onTap: () => onChanged(!value),
      child: Row(
        spacing: 16,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.text.titleSmall),
                Text(subtitle, style: context.text.bodySmall),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    ),
  );
}
