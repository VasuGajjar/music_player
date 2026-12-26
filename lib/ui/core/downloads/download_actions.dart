import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/models/track.dart';
import '../toast/toast_cubit.dart';
import 'downloads_cubit.dart';

/// Saving, with the messages that go with it.
extension DownloadActions on BuildContext {
  Future<void> toggleSaved(Track track) =>
      _report(read<DownloadsCubit>().toggle(track));

  Future<void> saveSong(Track track) =>
      _report(read<DownloadsCubit>().save(track));

  Future<void> saveSongs(List<Track> tracks) =>
      _report(read<DownloadsCubit>().saveAll(tracks));

  Future<void> _report(Future<SaveOutcome> saving) async {
    final toast = read<ToastCubit>();
    switch (await saving) {
      case SaveOutcome.started:
        break;
      case SaveOutcome.waiting:
        toast.show("Will save once you're on Wi-Fi.");
      case SaveOutcome.alreadySaved:
        toast.show('Already saved on this phone');
      case SaveOutcome.removed:
        toast.show('Removed from this phone');
      case SaveOutcome.offline:
        toast.show('Go online to save songs.');
    }
  }
}
