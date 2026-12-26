import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/catalog_repository.dart';
import '../../../domain/models/mood.dart';
import '../../../domain/models/playlist.dart';
import '../../core/load_status.dart';

class MoodState extends Equatable {
  const MoodState({required this.status, this.shelves = const []});

  final LoadStatus status;
  final List<PlaylistShelf> shelves;

  @override
  List<Object?> get props => [status, shelves];
}

/// The playlists for one mood.
class MoodCubit extends Cubit<MoodState> {
  MoodCubit(this._mood, {required this._catalog})
    : super(const MoodState(status: LoadStatus.loading));

  final Mood _mood;
  final CatalogRepository _catalog;

  Future<void> load() async {
    emit(const MoodState(status: LoadStatus.loading));
    try {
      final shelves = await _catalog.moodPlaylists(_mood);
      if (isClosed) return;
      emit(MoodState(status: LoadStatus.ready, shelves: shelves));
    } on Object catch (error, stackTrace) {
      if (isClosed) return;
      addError(error, stackTrace);
      emit(const MoodState(status: LoadStatus.failure));
    }
  }
}
