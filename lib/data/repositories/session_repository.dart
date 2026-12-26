import '../../domain/models/session.dart';

/// Who is using the app. What changes that may throw an `AuthFailure`, and
/// then leaves the session as it was.
abstract interface class SessionRepository {
  Session get current;
  Stream<Session> get changes;

  /// Makes a new account and signs in to it.
  Future<void> createAccount(String email, String password);
  Future<void> signIn(String email, String password);

  /// Emails a link to choose a new password, if [email] has an account.
  Future<void> sendPasswordReset(String email);
  Future<void> signOut();

  /// Deletes the account and all it holds. What is on this phone stays.
  Future<void> deleteAccount(String password);
  void dispose();
}
