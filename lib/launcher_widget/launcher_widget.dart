import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/repositories/download_repository.dart';
import '../data/repositories/playback_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../domain/models/track.dart';
import '../ui/core/theme/cover_palette.dart';
import '../ui/core/widgets/artwork_image.dart';

/// The widget on the phone's home screen, which Android calls the launcher.
///
/// Like a screen, it shows what [PlaybackRepository] says and passes on what is
/// tapped. `LauncherWidget.kt` draws it, and still does when the app is closed.
///
/// The app may run before that side of it does, and the other way round. So
/// `ready` from here and `attach` from there both start the conversation, and
/// nothing is shown before.
class LauncherWidget {
  LauncherWidget(this._playback, this._settings, this._downloads);

  static const channel = MethodChannel(
    'com.vasugajjar.music_player/launcher_widget',
  );

  /// Enough for the cover at its largest.
  static const _coverPixels = 400.0;

  final PlaybackRepository _playback;
  final SettingsRepository _settings;
  final DownloadRepository _downloads;
  late final List<StreamSubscription<void>> _subscriptions;
  final _openings = StreamController<void>();
  bool _attached = false;

  /// What the widget shows now.
  Map<String, Object?>? _shown;

  /// The song [_look] is for, or will be once its cover is there.
  Track? _dressed;
  ({String? cover, CoverPalette colours})? _look;

  /// Taps on the song, which ask for the player. Keeps those from before anyone
  /// listens, as a tap may be what started the app.
  Stream<void> get openings => _openings.stream;

  Future<void> start() async {
    channel.setMethodCallHandler(_onCall);
    _subscriptions = [
      for (final changes in [
        _playback.changes,
        // These decide whether the song can play.
        _settings.changes,
        _downloads.changes,
      ])
        changes.listen((_) => _show()),
    ];
    try {
      await channel.invokeMethod<void>('ready');
    } on MissingPluginException {
      // It will attach once it is there, if this phone has widgets at all.
    }
  }

  void dispose() {
    channel.setMethodCallHandler(null);
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    unawaited(_openings.close());
  }

  Future<void> _onCall(MethodCall call) async {
    switch ((call.method, call.arguments)) {
      case ('attach', _):
        _attached = true;
        _shown = null;
        await _show();
      case ('tap', 'open'):
        _openings.add(null);
      case ('tap', 'play'):
        if (!_playback.current.playing) await _playback.toggle();
      case ('tap', 'pause'):
        if (_playback.current.playing) await _playback.toggle();
      case ('tap', 'next'):
        await _playback.next();
      case ('tap', 'previous'):
        await _playback.previous();
    }
  }

  Future<void> _show() async {
    final state = _playback.current;
    final track = state.track;
    if (!_attached || track == null) return;
    _dress(track);
    final (:cover, :colours) = _look!;
    final next = {
      'title': track.title,
      'artist': track.artist,
      'cover': cover,
      'background': colours.background.toARGB32(),
      'ink': colours.ink.toARGB32(),
      'playing': state.playing,
      'waiting': state.playing && state.buffering,
      'canPlay': _playback.canPlay,
    };
    if (mapEquals(next, _shown)) return;
    _shown = next;
    await channel.invokeMethod<void>('show', next);
  }

  /// Picks the cover and colours for [track]. Until its cover has loaded, those of
  /// the last song stay: they change once that way, instead of twice.
  void _dress(Track track) {
    final before = _dressed;
    if (before?.id == track.id && before?.artworkUrl == track.artworkUrl) {
      return;
    }
    _dressed = track;
    final drawn = (cover: null, colours: CoverPalette.of(track.cover));
    if (track.artworkUrl case final url?) {
      _look ??= drawn;
      unawaited(_loadCover(track, artworkUrlFor(url, pixels: _coverPixels)));
    } else {
      _look = drawn;
    }
  }

  /// Android loads the cover, as Flutter can't be relied on to handle pictures
  /// while the app has no screen.
  Future<void> _loadCover(Track track, String address) async {
    final pixels = await channel.invokeMethod<Int32List>('cover', address);
    final colours = pixels == null
        ? null
        : await CoverPalette.fromPixels(Uint32List.sublistView(pixels));
    if (!identical(track, _dressed)) return;
    _look = colours == null
        ? (cover: null, colours: CoverPalette.of(track.cover))
        : (cover: address, colours: colours);
    await _show();
  }
}
