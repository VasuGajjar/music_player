import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/session_repository.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/labelled_text_field.dart';
import '../cubit/account_cubit.dart';
import 'account_form.dart';

/// Signs in to an account, or makes one first.
Future<void> showSignInSheet(BuildContext context) => showAppSheet(
  context,
  title: 'Your account',
  closeLabel: 'Cancel',
  builder: (_) => BlocProvider(
    create: (context) => AccountCubit(context.read()),
    child: const _SignIn(),
  ),
);

class _SignIn extends StatefulWidget {
  const _SignIn();

  @override
  State<_SignIn> createState() => _SignInState();
}

class _SignInState extends State<_SignIn> {
  // Known already if the session ended by itself.
  late final _email = TextEditingController(
    text: context.read<SessionRepository>().current.email,
  );
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final cubit = context.read<AccountCubit>();
    final worked = await cubit.enter(_email.text, _password.text);
    if (!worked || !mounted) return;
    // Lets the phone offer to remember the password.
    TextInput.finishAutofillContext();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AccountCubit>();
    final isCreating = context.select(
      (AccountCubit cubit) => cubit.state.isCreating,
    );
    return AccountForm(
      action: isCreating ? 'Create account' : 'Sign in',
      onSubmit: _submit,
      links: {
        if (isCreating)
          'I have an account': cubit.toggleCreating
        else ...{
          'Create an account': cubit.toggleCreating,
          'Forgot password?': () => cubit.resetPassword(_email.text),
        },
      },
      fields: [
        LabelledTextField(
          label: 'Email',
          hint: 'you@example.com',
          controller: _email,
          kind: TextFieldKind.email,
          onSubmitted: FocusScope.of(context).nextFocus,
        ),
        LabelledTextField(
          label: 'Password',
          hint: isCreating ? 'At least 6 characters' : '',
          controller: _password,
          kind: isCreating ? TextFieldKind.newPassword : TextFieldKind.password,
          onSubmitted: _submit,
        ),
      ],
    );
  }
}
