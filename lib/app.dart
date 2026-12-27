import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'config/dependencies.dart';
import 'routing/app_router.dart';
import 'routing/routes.dart';
import 'ui/core/downloads/downloads_cubit.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/core/toast/toast_cubit.dart';
import 'ui/core/toast/toast_host.dart';
import 'ui/player/cubit/player_cubit.dart';
import 'ui/player/player_actions.dart';
import 'ui/settings/cubit/settings_cubit.dart';

class RejoyApp extends StatefulWidget {
  /// Takes ownership of [dependencies], and disposes them with the app.
  const RejoyApp({
    required this.dependencies,
    super.key,
    this.initialLocation = Routes.home,
  });

  final Dependencies dependencies;
  final String initialLocation;

  @override
  State<RejoyApp> createState() => _RejoyAppState();
}

class _RejoyAppState extends State<RejoyApp> {
  late final GoRouter _router = createRouter(
    initialLocation: widget.initialLocation,
  );

  /// Other phones may have changed something while this one was in a pocket.
  late final _lifecycle = AppLifecycleListener(
    onResume: widget.dependencies.sync.syncNow,
  );

  /// Listening from the start, before the first song can fail.
  late final _toast = ToastCubit(
    announcements: widget.dependencies.playback.failures.map(
      playbackFailureMessage,
    ),
  );

  late final StreamSubscription<void> _playerRequests;

  @override
  void initState() {
    super.initState();
    _lifecycle;
    _toast;
    _playerRequests = widget.dependencies.playerRequests.listen(
      (_) => _openPlayer(),
    );
  }

  Future<void> _openPlayer() async {
    // Before the first frame there is no page yet to put it on.
    await WidgetsBinding.instance.endOfFrame;
    final playback = widget.dependencies.playback;
    if (!mounted || playback.current.track == null) return;
    if (_router.state.uri.path != Routes.player) {
      unawaited(_router.push(Routes.player));
    }
    if (!playback.canPlay) _toast.show(songNotSavedMessage);
  }

  @override
  void dispose() {
    unawaited(_playerRequests.cancel());
    unawaited(_toast.close());
    _lifecycle.dispose();
    _router.dispose();
    widget.dependencies.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.dependencies;
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: d.catalog),
        RepositoryProvider.value(value: d.settings),
        RepositoryProvider.value(value: d.session),
        RepositoryProvider.value(value: d.sync),
        RepositoryProvider.value(value: d.library),
        RepositoryProvider.value(value: d.history),
        RepositoryProvider.value(value: d.downloads),
        RepositoryProvider.value(value: d.playback),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: _toast),
          BlocProvider(
            create: (_) => SettingsCubit(d.settings, d.session, d.sync),
          ),
          BlocProvider(create: (_) => DownloadsCubit(d.downloads, d.settings)),
          BlocProvider(
            create: (_) =>
                PlayerCubit(d.playback, d.library, d.session, d.catalog),
          ),
        ],
        child: MaterialApp.router(
          title: 'Rejoy',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          routerConfig: _router,
          builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light,
            child: ToastHost(child: child!),
          ),
        ),
      ),
    );
  }
}
