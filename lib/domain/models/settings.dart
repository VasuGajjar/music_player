import 'package:equatable/equatable.dart';

class Settings extends Equatable {
  const Settings({this.offline = false, this.wifiOnly = true});

  /// Only play what's saved on this phone.
  final bool offline;

  /// Keep downloads off mobile data.
  final bool wifiOnly;

  Settings copyWith({bool? offline, bool? wifiOnly}) => Settings(
    offline: offline ?? this.offline,
    wifiOnly: wifiOnly ?? this.wifiOnly,
  );

  @override
  List<Object?> get props => [offline, wifiOnly];
}
