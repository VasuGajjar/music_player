import 'package:equatable/equatable.dart';

import 'track.dart';

/// A song saved, or being saved, on this phone.
class Download extends Equatable {
  const Download({
    required this.track,
    required this.percent,
    this.megabytes = 0,
    this.hasFailed = false,
  });

  final Track track;

  /// From 0 to 100.
  final int percent;
  final int megabytes;

  /// Whether saving stopped before the end and won't go on by itself.
  final bool hasFailed;

  bool get isComplete => percent >= 100;

  /// The same, from the start.
  Download get waiting => copyWith(percent: 0);

  Download copyWith({
    Track? track,
    int? percent,
    int? megabytes,
    bool? hasFailed,
  }) => Download(
    track: track ?? this.track,
    percent: percent ?? this.percent,
    megabytes: megabytes ?? this.megabytes,
    hasFailed: hasFailed ?? this.hasFailed,
  );

  @override
  List<Object?> get props => [track, percent, megabytes, hasFailed];
}
