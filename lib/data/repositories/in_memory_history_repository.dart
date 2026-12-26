import '../../domain/models/track.dart';
import 'history_repository.dart';
import 'observed.dart';

class InMemoryHistoryRepository implements HistoryRepository {
  InMemoryHistoryRepository([List<Track> initial = const []])
    : _tracks = Observed(List.unmodifiable(initial));

  static const _maxLength = 50;

  final Observed<List<Track>> _tracks;

  @override
  List<Track> get current => _tracks.value;

  @override
  Stream<List<Track>> get changes => _tracks.changes;

  @override
  void add(Track track) => _tracks.value = List.unmodifiable(
    [
      track,
      for (final t in current)
        if (t.id != track.id) t,
    ].take(_maxLength),
  );

  @override
  void dispose() => _tracks.close();
}
