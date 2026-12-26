import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/models/track.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/load_message.dart';
import '../../core/widgets/track_action_list.dart';
import '../cubit/add_songs_cubit.dart';

Future<void> showAddSongsSheet(BuildContext context, String playlistId) =>
    showAppSheet(
      context,
      title: 'Add songs',
      builder: (_) => BlocProvider(
        create: (context) => AddSongsCubit(
          playlistId,
          catalog: context.read(),
          library: context.read(),
        )..load(),
        child: BlocBuilder<AddSongsCubit, List<Track>?>(
          builder: (context, tracks) => tracks == null
              ? const LoadingMessage()
              : TrackActionList(
                  tracks: tracks,
                  action: 'Add',
                  onTap: context.read<AddSongsCubit>().add,
                ),
        ),
      ),
    );
