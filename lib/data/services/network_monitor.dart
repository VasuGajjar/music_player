import 'package:connectivity_plus/connectivity_plus.dart';

enum Network {
  none,

  /// Mobile data, which may cost money.
  metered,
  unmetered,
}

abstract interface class NetworkMonitor {
  Network get current;
  Stream<Network> get changes;
}

/// Asks Android.
class ConnectivityMonitor implements NetworkMonitor {
  ConnectivityMonitor._(this.current) {
    changes = Connectivity().onConnectivityChanged
        .map((results) => current = _read(results))
        .asBroadcastStream();
  }

  static Future<ConnectivityMonitor> start() async =>
      ConnectivityMonitor._(_read(await Connectivity().checkConnectivity()));

  @override
  Network current;

  @override
  late final Stream<Network> changes;

  static Network _read(List<ConnectivityResult> results) {
    if (results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet)) {
      return Network.unmetered;
    }
    return results.every((r) => r == ConnectivityResult.none)
        ? Network.none
        : Network.metered;
  }
}
