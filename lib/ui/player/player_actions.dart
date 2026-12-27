import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/models/playback_state.dart';
import '../../domain/models/track.dart';
import '../core/toast/toast_cubit.dart';
import 'cubit/player_cubit.dart';

const songNotSavedMessage = "That song isn't saved on this phone.";

String playbackFailureMessage(PlaybackFailure failure) => failure.gaveUp
    ? "Couldn't play ${failure.track.title}. Try again in a moment."
    : "Couldn't play ${failure.track.title}, so it was skipped.";

/// Playing, with the messages that go with it.
extension PlayerActions on BuildContext {
  Future<void> playSong(
    Track track, {
    List<Track>? queue,
    String? sourcePlaylistId,
  }) async {
    final toast = read<ToastCubit>();
    final played = await read<PlayerCubit>().play(
      track,
      queue: queue,
      sourcePlaylistId: sourcePlaylistId,
    );
    if (!played) toast.show(songNotSavedMessage);
  }

  Future<void> playSongs(List<Track> tracks, {String? sourcePlaylistId}) async {
    final toast = read<ToastCubit>();
    final played = await read<PlayerCubit>().playAll(
      tracks,
      sourcePlaylistId: sourcePlaylistId,
    );
    if (!played) toast.show('Nothing to play yet');
  }

  void queueSong(Track track) {
    final added = read<PlayerCubit>().addToQueue(track);
    read<ToastCubit>().show(added ? 'Added to queue' : 'Already in the queue');
  }

  Future<void> togglePlayback() async {
    final toast = read<ToastCubit>();
    if (!await read<PlayerCubit>().toggle()) toast.show(songNotSavedMessage);
  }
}
