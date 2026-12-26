import 'package:flutter/material.dart';

import '../../../domain/models/track.dart';
import '../theme/theme_context.dart';
import 'screen_scroll_view.dart';
import 'song_row.dart';

/// A sliver of songs under an optional [title], or [emptyText] when there are
/// none.
class SongList extends StatelessWidget {
  const SongList({
    required this.tracks,
    required this.emptyText,
    super.key,
    this.title,
    this.queue,
    this.sourcePlaylistId,
    this.addedBy = const {},
    this.swipeRemoves = false,
  });

  final List<Track> tracks;

  /// What tapping a song queues, if it is more than [tracks].
  final List<Track>? queue;
  final String emptyText;
  final String? title;
  final String? sourcePlaylistId;

  /// Who added each song, by track id.
  final Map<String, String> addedBy;

  /// Whether swiping a saved song left takes it off the phone.
  final bool swipeRemoves;

  @override
  Widget build(BuildContext context) => SliverMainAxisGroup(
    slivers: [
      if (title case final title?)
        ScreenSection(
          bottom: 8,
          child: Semantics(
            header: true,
            child: Text(title, style: context.text.titleLarge),
          ),
        ),
      if (tracks.isEmpty)
        ScreenSection(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              emptyText,
              style: context.text.bodyMedium!.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
        )
      else
        SliverList.builder(
          itemCount: tracks.length,
          itemBuilder: (context, index) {
            final track = tracks[index];
            return SongRow(
              key: ValueKey(track.id),
              track: track,
              queue: queue ?? tracks,
              sourcePlaylistId: sourcePlaylistId,
              addedBy: addedBy[track.id],
              swipeRemoves: swipeRemoves,
            );
          },
        ),
    ],
  );
}
