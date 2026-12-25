import 'package:equatable/equatable.dart';

class Session extends Equatable {
  const Session({required this.displayName, this.signedIn = false});

  /// The name friends see on a share link.
  final String displayName;
  final bool signedIn;

  Session copyWith({bool? signedIn}) =>
      Session(displayName: displayName, signedIn: signedIn ?? this.signedIn);

  @override
  List<Object?> get props => [displayName, signedIn];
}
