import 'package:equatable/equatable.dart';

enum SyncStatus {
  /// There is no account to sync with.
  off,
  syncing,
  upToDate,

  /// Goes on once there is internet.
  waiting,

  /// Will be tried again.
  failed,
}

/// How the library on this phone relates to the one in the account.
class SyncState extends Equatable {
  const SyncState(this.status, {this.tooLong = const []});

  final SyncStatus status;

  /// The names of playlists that are too long for the account, so changes to
  /// them stay on this phone.
  final List<String> tooLong;

  @override
  List<Object?> get props => [status, tooLong];
}
