import 'package:equatable/equatable.dart';

import 'track.dart';

/// A song saved, or being saved, on this phone.
class Download extends Equatable {
  const Download({
    required this.track,
    required this.percent,
    this.megabytes = 0,
  });

  final Track track;

  /// From 0 to 100.
  final int percent;
  final int megabytes;

  bool get isComplete => percent >= 100;

  Download copyWith({int? percent}) => Download(
    track: track,
    percent: percent ?? this.percent,
    megabytes: megabytes,
  );

  @override
  List<Object?> get props => [track, percent, megabytes];
}
