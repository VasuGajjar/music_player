import 'package:equatable/equatable.dart';

class Session extends Equatable {
  const Session({
    required this.displayName,
    this.email,
    this.signedIn = false,
    this.canSignIn = true,
    this.hasSharing = true,
  });

  /// The name friends see on a share link.
  final String displayName;

  /// The account's address. Also known after its session ended, until the user
  /// signs out.
  final String? email;
  final bool signedIn;

  /// Whether there are accounts to sign in to.
  final bool canSignIn;

  /// Whether playlists can be shared at all, by those who are signed in.
  final bool hasSharing;

  bool get canShare => signedIn && hasSharing;

  /// Whether the account can't be reached until its password is entered again,
  /// such as after it was changed on another phone.
  bool get needsNewSignIn => !signedIn && email != null;

  Session copyWith({bool? signedIn, bool? canSignIn}) => Session(
    displayName: displayName,
    email: email,
    signedIn: signedIn ?? this.signedIn,
    canSignIn: canSignIn ?? this.canSignIn,
    hasSharing: hasSharing,
  );

  @override
  List<Object?> get props => [
    displayName,
    email,
    signedIn,
    canSignIn,
    hasSharing,
  ];
}
