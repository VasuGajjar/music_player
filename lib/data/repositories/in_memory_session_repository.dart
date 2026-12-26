import '../../domain/models/session.dart';
import 'observed.dart';
import 'session_repository.dart';

/// Lets anyone in, with any password.
class InMemorySessionRepository implements SessionRepository {
  InMemorySessionRepository(Session initial) : _session = Observed(initial);

  final Observed<Session> _session;

  @override
  Session get current => _session.value;

  @override
  Stream<Session> get changes => _session.changes;

  @override
  Future<void> createAccount(String email, String password) =>
      signIn(email, password);

  @override
  Future<void> signIn(String email, String password) async =>
      _set(email: email.trim(), signedIn: true);

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signOut() async => _set(email: null, signedIn: false);

  @override
  Future<void> deleteAccount(String password) => signOut();

  @override
  void dispose() => _session.close();

  void _set({required String? email, required bool signedIn}) =>
      _session.value = Session(
        displayName: current.displayName,
        email: email,
        signedIn: signedIn,
        canSignIn: current.canSignIn,
        hasSharing: current.hasSharing,
      );
}
