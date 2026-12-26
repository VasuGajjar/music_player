import '../../domain/models/auth_failure.dart';

/// What to tell someone who tried to sign in or create an account.
String authMessage(AuthProblem problem) => switch (problem) {
  AuthProblem.wrongCredentials => "That email and password don't match.",
  AuthProblem.emailTaken => 'There is an account with that email already.',
  AuthProblem.weakPassword =>
    'That password is too easy to guess. Try a longer one.',
  AuthProblem.invalidEmail => "That doesn't look like an email address.",
  AuthProblem.tooManyAttempts =>
    'Too many tries. Wait a few minutes, then try again.',
  AuthProblem.accountDisabled => 'This account has been switched off.',
  AuthProblem.noConnection => "Can't connect. Check your internet.",
  AuthProblem.sessionEnded ||
  AuthProblem.unavailable => "That didn't work. Try again later.",
};
