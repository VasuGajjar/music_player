import 'package:equatable/equatable.dart';

import '../../../data/repositories/session_repository.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../domain/models/session.dart';
import '../../../domain/models/settings.dart';
import '../../core/cubit/watching_cubit.dart';

class SettingsState extends Equatable {
  const SettingsState({required this.settings, required this.session});

  final Settings settings;
  final Session session;

  bool get offline => settings.offline;
  bool get wifiOnly => settings.wifiOnly;
  bool get signedIn => session.signedIn;
  bool get canSignIn => session.canSignIn;

  @override
  List<Object?> get props => [settings, session];
}

/// Settings and sign-in, which several screens depend on.
class SettingsCubit extends WatchingCubit<SettingsState> {
  SettingsCubit(this._settings, this._session)
    : super(
        SettingsState(settings: _settings.current, session: _session.current),
      ) {
    watch(
      [_settings.changes, _session.changes],
      () => emit(
        SettingsState(settings: _settings.current, session: _session.current),
      ),
    );
  }

  final SettingsRepository _settings;
  final SessionRepository _session;

  Future<void> setOffline(bool offline) => _settings.setOffline(offline);

  Future<void> setWifiOnly(bool wifiOnly) => _settings.setWifiOnly(wifiOnly);

  Future<void> toggleSignIn() =>
      state.signedIn ? _session.signOut() : _session.signIn();
}
