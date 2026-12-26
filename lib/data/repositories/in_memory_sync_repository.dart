import '../../domain/models/sync_state.dart';
import 'sync_repository.dart';

/// Has no other phones to sync with.
class InMemorySyncRepository implements SyncRepository {
  const InMemorySyncRepository([
    this.current = const SyncState(SyncStatus.upToDate),
  ]);

  @override
  final SyncState current;

  @override
  Stream<SyncState> get changes => const Stream.empty();

  @override
  Future<void> syncNow() async {}

  @override
  void dispose() {}
}
