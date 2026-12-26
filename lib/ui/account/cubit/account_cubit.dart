import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/session_repository.dart';
import '../../../domain/models/auth_failure.dart';
import '../auth_messages.dart';

class AccountState extends Equatable {
  const AccountState({
    this.isCreating = false,
    this.isBusy = false,
    this.message,
  });

  /// Whether to make a new account instead of signing in to one.
  final bool isCreating;

  /// Whether an answer is still to come.
  final bool isBusy;

  /// What went wrong, or what happens next.
  final String? message;

  @override
  List<Object?> get props => [isCreating, isBusy, message];
}

/// A sheet that asks for a password, and does one thing with it at a time.
class AccountCubit extends Cubit<AccountState> {
  AccountCubit(this._session) : super(const AccountState());

  final SessionRepository _session;

  void toggleCreating() {
    if (!state.isBusy) emit(AccountState(isCreating: !state.isCreating));
  }

  /// Signs in or creates an account. Returns whether that worked.
  Future<bool> enter(String email, String password) async {
    if (email.trim().isEmpty || password.isEmpty) {
      _say('Enter your email and password.');
      return false;
    }
    return _try(
      () => state.isCreating
          ? _session.createAccount(email, password)
          : _session.signIn(email, password),
    );
  }

  Future<void> resetPassword(String email) async {
    if (email.trim().isEmpty) return _say('Enter your email first.');
    if (await _try(() => _session.sendPasswordReset(email))) {
      _say(
        'If ${email.trim()} has an account, an email is on its way with a link '
        'to choose a new password.',
      );
    }
  }

  /// Deletes the account. Returns whether that worked.
  Future<bool> delete(String password) async {
    if (password.isEmpty) {
      _say('Enter your password.');
      return false;
    }
    return _try(
      () => _session.deleteAccount(password),
      messages: const {
        AuthProblem.wrongCredentials: "That password isn't right.",
      },
    );
  }

  Future<bool> _try(
    Future<void> Function() action, {
    Map<AuthProblem, String> messages = const {},
  }) async {
    if (state.isBusy) return false;
    emit(AccountState(isCreating: state.isCreating, isBusy: true));
    try {
      await action();
      _say(null);
      return true;
    } on AuthFailure catch (failure) {
      _say(messages[failure.problem] ?? authMessage(failure.problem));
    } on Object catch (error, stackTrace) {
      if (!isClosed) addError(error, stackTrace);
      _say(authMessage(AuthProblem.unavailable));
    }
    return false;
  }

  void _say(String? message) {
    if (isClosed) return;
    emit(AccountState(isCreating: state.isCreating, message: message));
  }
}
