import '../../domain/models/session.dart';

abstract interface class SessionRepository {
  Session get current;
  Stream<Session> get changes;

  Future<void> signIn();
  Future<void> signOut();
  void dispose();
}
