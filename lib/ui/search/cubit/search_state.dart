part of 'search_cubit.dart';

/// What a search looks for.
enum SearchKind { songs, artists, playlists, videos }

class SearchState extends Equatable {
  const SearchState({
    required this.offline,
    this.query = '',
    this.kind = SearchKind.songs,
    this.status = LoadStatus.loading,
    this.results = const [],
    this.artists = const [],
    this.playlists = const [],
    this.videos = const [],
    this.moods = const [],
  });

  final bool offline;
  final String query;
  final SearchKind kind;
  final LoadStatus status;

  /// Matches for [query], or suggestions while it is empty.
  final List<Track> results;

  /// Matches for [query], when [searched] is that kind.
  final List<Artist> artists;
  final List<PlaylistShelf> playlists;
  final List<Track> videos;

  /// Empty until loaded, and when they couldn't be.
  final List<Mood> moods;

  bool get hasQuery => query.trim().isNotEmpty;

  /// Whether there is a choice of what to look for. Without a query there is
  /// nothing to look for, and offline there are only saved songs.
  bool get hasKinds => hasQuery && !offline;

  /// What is being looked for: [kind], where there is a choice.
  SearchKind get searched => hasKinds ? kind : SearchKind.songs;

  SearchState copyWith({
    bool? offline,
    String? query,
    SearchKind? kind,
    LoadStatus? status,
    List<Track>? results,
    List<Artist>? artists,
    List<PlaylistShelf>? playlists,
    List<Track>? videos,
    List<Mood>? moods,
  }) => SearchState(
    offline: offline ?? this.offline,
    query: query ?? this.query,
    kind: kind ?? this.kind,
    status: status ?? this.status,
    results: results ?? this.results,
    artists: artists ?? this.artists,
    playlists: playlists ?? this.playlists,
    videos: videos ?? this.videos,
    moods: moods ?? this.moods,
  );

  @override
  List<Object?> get props => [
    offline,
    query,
    kind,
    status,
    results,
    artists,
    playlists,
    videos,
    moods,
  ];
}
