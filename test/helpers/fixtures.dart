import 'dart:convert';
import 'dart:io';

/// A trimmed response from YouTube Music, recorded on 25 December 2026.
Map<String, Object?> musicFixture(String name) =>
    jsonDecode(musicFixtureText(name)) as Map<String, Object?>;

String musicFixtureText(String name) =>
    File('test/fixtures/youtube_music/$name.json').readAsStringSync();
