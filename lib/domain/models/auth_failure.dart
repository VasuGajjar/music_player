/// Why signing in, or something that needs it, didn't work.
enum AuthProblem {
  wrongCredentials,
  emailTaken,
  weakPassword,
  invalidEmail,
  tooManyAttempts,
  accountDisabled,

  /// The account was deleted or its password changed since signing in.
  sessionEnded,
  noConnection,

  /// Anything else. Trying again later may help.
  unavailable,
}

class AuthFailure implements Exception {
  const AuthFailure(this.problem);

  final AuthProblem problem;

  @override
  String toString() => 'AuthFailure: ${problem.name}';
}
