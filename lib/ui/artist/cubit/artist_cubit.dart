import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/catalog_repository.dart';
import '../../../domain/models/artist_profile.dart';
import '../../../domain/models/track.dart';
import '../../core/load_status.dart';

class ArtistState extends Equatable {
  const ArtistState({
    required this.status,
    this.profile,
    this.gettingSongs = false,
  });

  final LoadStatus status;

  /// Null until loaded, and when there is no such artist.
  final ArtistProfile? profile;

  /// Whether all top songs are on their way, to be played.
  final bool gettingSongs;

  @override
  List<Object?> get props => [status, profile, gettingSongs];
}

/// An artist's profile.
class ArtistCubit extends Cubit<ArtistState> {
  ArtistCubit(this.id, {required this._catalog})
    : super(const ArtistState(status: LoadStatus.loading));

  final String id;
  final CatalogRepository _catalog;

  Future<void> load() async {
    emit(const ArtistState(status: LoadStatus.loading));
    try {
      final profile = await _catalog.artist(id);
      if (isClosed) return;
      emit(ArtistState(status: LoadStatus.ready, profile: profile));
    } on Object catch (error, stackTrace) {
      if (isClosed) return;
      addError(error, stackTrace);
      emit(const ArtistState(status: LoadStatus.failure));
    }
  }

  /// All top songs, or the few on the page if the rest can't be had.
  Future<List<Track>> allTopSongs() async {
    final profile = state.profile!;
    final all = profile.topSongsId;
    if (all == null) return profile.topSongs;
    emit(
      ArtistState(status: state.status, profile: profile, gettingSongs: true),
    );
    var songs = const <Track>[];
    try {
      final playlist = await _catalog.playlist(all);
      songs = [
        for (final track in playlist?.tracks ?? const <Track>[])
          if (!track.isVideo) track,
      ];
    } on Object catch (error, stackTrace) {
      if (!isClosed) addError(error, stackTrace);
    }
    if (!isClosed) emit(ArtistState(status: state.status, profile: profile));
    return songs.isEmpty ? profile.topSongs : songs;
  }
}
