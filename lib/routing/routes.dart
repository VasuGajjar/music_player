import '../domain/models/mood.dart';

/// Every address in the app.
abstract final class Routes {
  static const home = '/home';
  static const search = '/search';
  static const library = '/library';

  /// The library's "Saved on phone" side.
  static const saved = '$library?$showParam=$showSaved';
  static const player = '/player';

  static const showParam = 'show';
  static const showSaved = 'saved';
  static const nameParam = 'name';

  /// A playlist, opened from the page at [under], which is where Back leads.
  static String playlist(String id, {String under = library}) =>
      _below(under, 'playlist/$id');

  /// An artist, on the tab at [under]. Push it, as artists lead to one another
  /// without end and Back should lead through them all.
  static String artist(String id, {String under = home}) =>
      _below(under, 'artist/$id');

  /// The tab that the page at [address] is on, or Home if it isn't on any.
  static String tabOf(Uri address) => const [home, search, library].firstWhere(
    (tab) => '/${address.pathSegments.firstOrNull}' == tab,
    orElse: () => home,
  );

  /// The playlists for a mood. Its name goes along to be the page's title.
  static String mood(Mood mood) => Uri(
    path: '$search/mood/${Uri.encodeComponent(mood.id)}',
    queryParameters: {nameParam: mood.name},
  ).toString();

  static String join(String id) => '/join/$id';

  static String _below(String page, String path) {
    final parent = Uri.parse(page);
    return parent.replace(path: '${parent.path}/$path').toString();
  }
}
