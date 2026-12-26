import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/theme_context.dart';

const _maxHeight = 640.0;

/// The space on either side of a sheet's content.
const sheetInset = 20.0;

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
}) => showAppSliverSheet(
  context,
  title: title,
  closeLabel: closeLabel,
  builder: (context) => SliverToBoxAdapter(child: builder(context)),
);

/// The same, for a sheet whose content is a sliver, such as a long list. With
/// [fullWidth] it runs to the edges, and has to keep [sheetInset] itself.
Future<T?> showAppSliverSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
  String closeLabel = 'Done',
  bool fullWidth = false,
}) => showModalBottomSheet<T>(
  context: Navigator.of(context, rootNavigator: true).context,
  isScrollControlled: true,
  constraints: const BoxConstraints(maxWidth: 600),
  builder: (context) => _AppSheet(
    title: title,
    closeLabel: closeLabel,
    inset: fullWidth ? 0 : sheetInset,
    sliver: Builder(builder: builder),
  ),
);

class _AppSheet extends StatelessWidget {
  const _AppSheet({
    required this.title,
    required this.closeLabel,
    required this.inset,
    required this.sliver,
  });

  final String title;
  final String closeLabel;
  final double inset;
  final Widget sliver;

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final padding = MediaQuery.viewPaddingOf(context);
    final room = MediaQuery.heightOf(context) - keyboard - padding.top - 24;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: min(_maxHeight, room)),
        child: CustomScrollView(
          shrinkWrap: true,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                sheetInset,
                20,
                sheetInset,
                18,
              ),
              sliver: SliverToBoxAdapter(
                child: Row(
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
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                inset,
                0,
                inset,
                keyboard > 0 ? 20 : max(28, padding.bottom + 12),
              ),
              sliver: sliver,
            ),
          ],
        ),
      ),
    );
  }
}
