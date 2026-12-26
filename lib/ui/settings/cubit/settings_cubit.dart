import 'package:equatable/equatable.dart';

import '../../../data/repositories/session_repository.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../data/repositories/sync_repository.dart';
import '../../../domain/models/session.dart';
import '../../../domain/models/settings.dart';
import '../../../domain/models/sync_state.dart';
import '../../core/cubit/watching_cubit.dart';

class SettingsState extends Equatable {
  const SettingsState({
    required this.settings,
    required this.session,
    required this.sync,
  });

  final Settings settings;
  final Session session;
  final SyncState sync;

  bool get offline => settings.offline;
  bool get wifiOnly => settings.wifiOnly;
  bool get signedIn => session.signedIn;
  bool get canSignIn => session.canSignIn;
  bool get canShare => session.canShare;

  @override
  List<Object?> get props => [settings, session, sync];
}

/// Settings, sign-in and syncing, which several screens depend on.
class SettingsCubit extends WatchingCubit<SettingsState> {
  SettingsCubit(this._settings, this._session, this._sync)
    : super(_compose(_settings, _session, _sync)) {
    watch([
      _settings.changes,
      _session.changes,
      _sync.changes,
    ], () => emit(_compose(_settings, _session, _sync)));
  }

  final SettingsRepository _settings;
  final SessionRepository _session;
  final SyncRepository _sync;

  static SettingsState _compose(
    SettingsRepository settings,
    SessionRepository session,
    SyncRepository sync,
  ) => SettingsState(
    settings: settings.current,
    session: session.current,
    sync: sync.current,
  );

  Future<void> setOffline(bool offline) => _settings.setOffline(offline);

  Future<void> setWifiOnly(bool wifiOnly) => _settings.setWifiOnly(wifiOnly);

  Future<void> signOut() => _session.signOut();
}
