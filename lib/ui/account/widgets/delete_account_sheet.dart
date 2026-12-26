import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/labelled_text_field.dart';
import '../cubit/account_cubit.dart';
import 'account_form.dart';

/// Deletes the account, once its password shows that the owner is asking.
Future<void> showDeleteAccountSheet(BuildContext context) => showAppSheet(
  context,
  title: 'Delete account?',
  closeLabel: 'Cancel',
  builder: (_) => BlocProvider(
    create: (context) => AccountCubit(context.read()),
    child: const _DeleteAccount(),
  ),
);

class _DeleteAccount extends StatefulWidget {
  const _DeleteAccount();

  @override
  State<_DeleteAccount> createState() => _DeleteAccountState();
}

class _DeleteAccountState extends State<_DeleteAccount> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final deleted = await context.read<AccountCubit>().delete(_password.text);
    if (deleted && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AccountForm(
    action: 'Delete account',
    onSubmit: _submit,
    fields: [
      const Text(
        'Your account and the copy of your playlists and likes in it will be '
        'gone for good. Playlists on this phone stay.',
      ),
      LabelledTextField(
        label: 'Password',
        hint: '',
        controller: _password,
        kind: TextFieldKind.password,
        onSubmitted: _submit,
      ),
    ],
  );
}
