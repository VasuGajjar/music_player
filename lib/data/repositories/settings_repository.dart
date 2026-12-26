import '../../domain/models/settings.dart';

abstract interface class SettingsRepository {
  Settings get current;
  Stream<Settings> get changes;

  Future<void> setOffline(bool offline);
  Future<void> setWifiOnly(bool wifiOnly);
  void dispose();
}
