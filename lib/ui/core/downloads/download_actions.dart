import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/models/track.dart';
import '../toast/toast_cubit.dart';
import 'downloads_cubit.dart';

const _goOnline = 'Go online to save songs.';

/// Saving, with the messages that go with it.
extension DownloadActions on BuildContext {
  Future<void> toggleSaved(Track track) async {
    final toast = read<ToastCubit>();
    switch (await read<DownloadsCubit>().toggle(track)) {
      case SaveOutcome.started:
        break;
      case SaveOutcome.removed:
        toast.show('Removed from this phone');
      case SaveOutcome.offline:
        toast.show(_goOnline);
    }
  }

  Future<void> saveSongs(List<Track> tracks) async {
    final toast = read<ToastCubit>();
    if (!await read<DownloadsCubit>().saveAll(tracks)) toast.show(_goOnline);
  }
}
