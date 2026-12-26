import '../../domain/models/settings.dart';
import 'observed.dart';
import 'settings_repository.dart';

class InMemorySettingsRepository implements SettingsRepository {
  InMemorySettingsRepository([Settings initial = const Settings()])
    : _settings = Observed(initial);

  final Observed<Settings> _settings;

  @override
  Settings get current => _settings.value;

  @override
  Stream<Settings> get changes => _settings.changes;

  @override
  Future<void> setOffline(bool offline) async =>
      _settings.value = current.copyWith(offline: offline);

  @override
  Future<void> setWifiOnly(bool wifiOnly) async =>
      _settings.value = current.copyWith(wifiOnly: wifiOnly);

  @override
  void dispose() => _settings.close();
}
