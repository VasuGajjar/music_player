import '../../domain/models/sync_state.dart';

/// Keeps the library the same on all of the user's phones.
abstract interface class SyncRepository {
  SyncState get current;
  Stream<SyncState> get changes;

  /// Looks for changes on other phones, and passes on those made here. Never
  /// throws: [current] tells how it went.
  Future<void> syncNow();
  void dispose();
}
