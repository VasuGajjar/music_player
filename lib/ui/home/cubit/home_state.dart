part of 'home_cubit.dart';

class HomeState extends Equatable {
  const HomeState({
    required this.offline,
    required this.playlists,
    required this.saved,
    this.status = LoadStatus.loading,
    this.newReleases = const [],
    this.curated = const [],
    this.recentlyPlayed = const [],
  });

  final bool offline;

  /// The user's newest playlists, for the shortcut tiles.
  final List<Playlist> playlists;

  /// Songs that can play offline.
  final List<Track> saved;

  /// How loading the lists below is going. They come from the network.
  final LoadStatus status;
  final List<Track> newReleases;
  final List<Playlist> curated;
  final List<Track> recentlyPlayed;

  HomeState copyWith({
    bool? offline,
    List<Playlist>? playlists,
    List<Track>? saved,
    LoadStatus? status,
    List<Track>? newReleases,
    List<Playlist>? curated,
    List<Track>? recentlyPlayed,
  }) => HomeState(
    offline: offline ?? this.offline,
    playlists: playlists ?? this.playlists,
    saved: saved ?? this.saved,
    status: status ?? this.status,
    newReleases: newReleases ?? this.newReleases,
    curated: curated ?? this.curated,
    recentlyPlayed: recentlyPlayed ?? this.recentlyPlayed,
  );

  @override
  List<Object?> get props => [
    offline,
    playlists,
    saved,
    status,
    newReleases,
    curated,
    recentlyPlayed,
  ];
}
