import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/theme_context.dart';
import '../../core/widgets/pill_button.dart';
import '../cubit/account_cubit.dart';

/// Fields, what came of them, and a button that does it. Follows the
/// [AccountCubit] around it.
class AccountForm extends StatelessWidget {
  const AccountForm({
    required this.fields,
    required this.action,
    required this.onSubmit,
    super.key,
    this.links = const {},
  });

  final List<Widget> fields;
  final String action;
  final VoidCallback onSubmit;

  /// What else can be done, below the button.
  final Map<String, VoidCallback> links;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AccountCubit>().state;
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          ...fields,
          if (state.message case final message?)
            Semantics(
              liveRegion: true,
              child: Text(message, style: context.text.bodyMedium),
            ),
          PillButton.large(
            label: state.isBusy ? 'One moment…' : action,
            background: context.colors.primary,
            foreground: context.colors.onPrimary,
            onPressed: onSubmit,
          ),
          if (links.isNotEmpty)
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                for (final MapEntry(key: label, value: onPressed)
                    in links.entries)
                  TextButton(onPressed: onPressed, child: Text(label)),
              ],
            ),
        ],
      ),
    );
  }
}
