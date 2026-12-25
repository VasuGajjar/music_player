import 'package:music_player/domain/models/cover_style.dart';
import 'package:music_player/domain/models/track.dart';

/// A throwaway track for tests that don't care about its details.
Track track(String id, {int seconds = 200}) => Track(
  id: id,
  title: 'Song $id',
  artist: 'Artist $id',
  length: Duration(seconds: seconds),
  mood: 'Focus',
  cover: CoverStyle.lanterns,
);
