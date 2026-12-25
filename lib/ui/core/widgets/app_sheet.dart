import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/theme_context.dart';

const _maxHeight = 640.0;

/// Opens a sheet over the whole app, mini player and tabs included.
///
/// It looks the same wherever it's opened from: a sheet takes on the theme
/// around its context, so this one starts from the root navigator, outside any
/// CoverTheme.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
  String closeLabel = 'Done',
}) => showModalBottomSheet<T>(
  context: Navigator.of(context, rootNavigator: true).context,
  isScrollControlled: true,
  constraints: const BoxConstraints(maxWidth: 600),
  builder: (context) => _AppSheet(
    title: title,
    closeLabel: closeLabel,
    child: Builder(builder: builder),
  ),
);

class _AppSheet extends StatelessWidget {
  const _AppSheet({
    required this.title,
    required this.closeLabel,
    required this.child,
  });

  final String title;
  final String closeLabel;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final padding = MediaQuery.viewPaddingOf(context);
    final room = MediaQuery.heightOf(context) - keyboard - padding.top - 24;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: min(_maxHeight, room)),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            keyboard > 0 ? 20 : max(28, padding.bottom + 12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 18,
            children: [
              Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(title, style: context.text.headlineSmall),
                    ),
                  ),
                  TextButton(
                    // The word can be narrower than its touch area.
                    style: TextButton.styleFrom(
                      alignment: AlignmentDirectional.centerEnd,
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: Text(closeLabel),
                  ),
                ],
              ),
              child,
            ],
          ),
        ),
      ),
    );
  }
}
