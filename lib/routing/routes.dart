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

  static String playlist(String id) => '$library/playlist/$id';
  static String join(String id) => '/join/$id';
}
