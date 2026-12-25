import '../../domain/models/session.dart';
import 'observed.dart';
import 'session_repository.dart';

class InMemorySessionRepository implements SessionRepository {
  InMemorySessionRepository(Session initial) : _session = Observed(initial);

  final Observed<Session> _session;

  @override
  Session get current => _session.value;

  @override
  Stream<Session> get changes => _session.changes;

  @override
  Future<void> signIn() async =>
      _session.value = current.copyWith(signedIn: true);

  @override
  Future<void> signOut() async =>
      _session.value = current.copyWith(signedIn: false);

  @override
  void dispose() => _session.close();
}
