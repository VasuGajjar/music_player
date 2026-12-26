import 'package:flutter/material.dart';

import '../theme/theme_context.dart';

/// A tab's title, with an optional button on the right.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({required this.title, super.key, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(title, style: context.text.headlineMedium),
        ),
      ),
      ?action,
    ],
  );
}
