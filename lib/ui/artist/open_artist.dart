import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../routing/routes.dart';

extension OpenArtist on BuildContext {
  /// Opens the profile of the artist called [id] on the open tab, over what it
  /// shows now. If a player is in front of that, it closes.
  void openArtist(String id) {
    final router = GoRouter.of(this);
    if (router.state.uri.path == Routes.player) {
      if (!router.canPop()) return router.go(Routes.artist(id));
      router.pop();
    }
    final address = Routes.artist(id, under: Routes.tabOf(router.state.uri));
    // Coming back from the player to the artist who is playing.
    if (router.state.uri.toString() == address) return;
    router.push(address);
  }
}
