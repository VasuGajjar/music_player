import 'package:equatable/equatable.dart';

class Session extends Equatable {
  const Session({
    required this.displayName,
    this.signedIn = false,
    this.canSignIn = true,
  });

  /// The name friends see on a share link.
  final String displayName;
  final bool signedIn;

  /// Whether there are accounts to sign in to.
  final bool canSignIn;

  Session copyWith({bool? signedIn, bool? canSignIn}) => Session(
    displayName: displayName,
    signedIn: signedIn ?? this.signedIn,
    canSignIn: canSignIn ?? this.canSignIn,
  );

  @override
  List<Object?> get props => [displayName, signedIn, canSignIn];
}
