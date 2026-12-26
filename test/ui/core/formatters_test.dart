import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/domain/models/cover_style.dart';
import 'package:music_player/domain/models/playlist.dart';
import 'package:music_player/domain/models/track.dart';
import 'package:music_player/ui/core/formatters.dart';

import '../../helpers/tracks.dart';

Playlist _playlist({
  int songs = 0,
  List<Member> members = const [],
  PlaylistSource source = PlaylistSource.own,
}) => Playlist(
  id: 'p',
  name: 'P',
  cover: CoverStyle.bus,
  entries: [for (var i = 0; i < songs; i++) PlaylistEntry(track: track('$i'))],
  members: members,
  source: source,
);

void main() {
  test('durations read as minutes and seconds', () {
    expect(formatDuration(const Duration(seconds: 72)), '1:12');
    expect(formatDuration(const Duration(seconds: 5)), '0:05');
  });

  test('durations over an hour include hours', () {
    expect(formatDuration(const Duration(seconds: 3725)), '1:02:05');
  });

  test('song counts are singular for one song', () {
    expect(songCount(0), '0 songs');
    expect(songCount(1), '1 song');
    expect(songCount(5), '5 songs');
  });

  test('counts videos apart from songs', () {
    const video = Track(
      id: 'v',
      title: 'V',
      artist: 'A',
      cover: CoverStyle.bus,
      isVideo: true,
    );
    expect(trackCount([track('a'), track('b')]), '2 songs');
    expect(trackCount([track('a'), video]), '1 song and 1 video');
    expect(trackCount([video, video]), '0 songs and 2 videos');
  });

  test('playlist subtitle names the friends on it', () {
    final playlist = _playlist(
      songs: 5,
      members: const [
        Member(name: 'Riya', kind: MemberKind.signedIn),
        Member(name: 'Dev', kind: MemberKind.guest),
      ],
    );

    expect(playlistSubtitle(playlist), '5 songs, with Riya and Dev');
  });

  test('playlist subtitle lists three or more friends with commas', () {
    final playlist = _playlist(
      songs: 1,
      members: const [
        Member(name: 'Riya', kind: MemberKind.signedIn),
        Member(name: 'Dev', kind: MemberKind.guest),
        Member(name: 'Asha', kind: MemberKind.guest),
      ],
    );

    expect(playlistSubtitle(playlist), '1 song, with Riya, Dev and Asha');
  });

  test('playlist subtitle credits YouTube Music', () {
    final playlist = _playlist(songs: 4, source: PlaylistSource.youtubeMusic);

    expect(playlistSubtitle(playlist), '4 songs, by YouTube Music');
  });
}
