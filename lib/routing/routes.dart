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
  static String playlist(String id, {String under = library}) {
    final parent = Uri.parse(under);
    return parent.replace(path: '${parent.path}/playlist/$id').toString();
  }

  /// The playlists for a mood. Its name goes along to be the page's title.
  static String mood(Mood mood) => Uri(
    path: '$search/mood/${Uri.encodeComponent(mood.id)}',
    queryParameters: {nameParam: mood.name},
  ).toString();

  static String join(String id) => '/join/$id';
}
