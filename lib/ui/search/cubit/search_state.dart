part of 'search_cubit.dart';

class SearchState extends Equatable {
  const SearchState({
    required this.offline,
    this.query = '',
    this.status = LoadStatus.loading,
    this.results = const [],
  });

  final bool offline;
  final String query;
  final LoadStatus status;

  /// Matches for [query], or suggestions while it is empty.
  final List<Track> results;

  bool get hasQuery => query.trim().isNotEmpty;

  SearchState copyWith({
    bool? offline,
    String? query,
    LoadStatus? status,
    List<Track>? results,
  }) => SearchState(
    offline: offline ?? this.offline,
    query: query ?? this.query,
    status: status ?? this.status,
    results: results ?? this.results,
  );

  @override
  List<Object?> get props => [offline, query, status, results];
}
