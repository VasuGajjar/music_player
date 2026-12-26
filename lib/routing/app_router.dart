import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../ui/artist/widgets/artist_screen.dart';
import '../ui/home/widgets/home_screen.dart';
import '../ui/join/widgets/join_screen.dart';
import '../ui/library/widgets/library_screen.dart';
import '../ui/mood/widgets/mood_screen.dart';
import '../ui/player/widgets/player_screen.dart';
import '../ui/playlist/widgets/playlist_screen.dart';
import '../ui/search/widgets/search_screen.dart';
import '../ui/shell/app_shell.dart';
import 'routes.dart';

/// Builds the app's router: three tabs that keep their own history, with the
/// player and invitations opening over all of them.
///
/// Every route names its page. go_router's default pages look for the
/// `material_ui` package's MaterialApp, so with `flutter/material` they would
/// silently lose their transitions.
GoRouter createRouter({required String initialLocation}) => GoRouter(
  initialLocation: initialLocation,
  onException: (context, state, router) => router.go(Routes.home),
  routes: [
    StatefulShellRoute.indexedStack(
      pageBuilder: (context, state, shell) => MaterialPage(
        key: state.pageKey,
        child: AppShell(shell: shell),
      ),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.home,
              pageBuilder: (context, state) =>
                  MaterialPage(key: state.pageKey, child: const HomeScreen()),
              routes: [_playlistRoute(), _artistRoute()],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.search,
              pageBuilder: (context, state) =>
                  MaterialPage(key: state.pageKey, child: const SearchScreen()),
              routes: [
                GoRoute(
                  path: 'mood/:mood',
                  pageBuilder: (context, state) => MaterialPage(
                    key: state.pageKey,
                    child: MoodScreen(
                      id: state.pathParameters['mood']!,
                      name: state.uri.queryParameters[Routes.nameParam] ?? '',
                    ),
                  ),
                  routes: [_playlistRoute()],
                ),
                _playlistRoute(),
                _artistRoute(),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.library,
              pageBuilder: (context, state) => MaterialPage(
                key: state.pageKey,
                child: LibraryScreen(
                  showSaved:
                      state.uri.queryParameters[Routes.showParam] ==
                      Routes.showSaved,
                ),
              ),
              routes: [_playlistRoute(), _artistRoute()],
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: Routes.player,
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        fullscreenDialog: true,
        transitionsBuilder: _slideUp,
        child: const PlayerScreen(),
      ),
    ),
    GoRoute(
      path: '/join/:id',
      pageBuilder: (context, state) => MaterialPage(
        key: state.pageKey,
        child: JoinScreen(playlistId: state.pathParameters['id']!),
      ),
    ),
  ],
);

/// Under every page that lists playlists, so Back returns to that page.
GoRoute _playlistRoute() => GoRoute(
  path: 'playlist/:id',
  pageBuilder: (context, state) => MaterialPage(
    key: state.pageKey,
    child: PlaylistScreen(id: state.pathParameters['id']!),
  ),
);

GoRoute _artistRoute() => GoRoute(
  path: 'artist/:id',
  pageBuilder: (context, state) => MaterialPage(
    key: state.pageKey,
    child: ArtistScreen(id: state.pathParameters['id']!),
  ),
);

Widget _slideUp(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) => SlideTransition(
  position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(
    CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    ),
  ),
  child: child,
);
