import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/library_repository.dart';
import '../../../data/repositories/session_repository.dart';
import '../../../domain/models/playlist.dart';

/// An invitation to a playlist, seen from a friend's side. The state is the
/// playlist, or null if the link leads nowhere.
class JoinCubit extends Cubit<Playlist?> {
  JoinCubit(
    String playlistId, {
    required LibraryRepository library,
    required SessionRepository session,
  }) : _library = library,
       ownerName = session.current.displayName,
       super(library.current.own.where((p) => p.id == playlistId).firstOrNull);

  final LibraryRepository _library;
  final String ownerName;

  /// Joins with just a name. Returns the name used, or null if the owner asks
  /// friends to sign in.
  Future<String?> joinAsGuest(String name) async =>
      state!.requiresSignIn ? null : _join(name, 'Guest', MemberKind.guest);

  /// Joins with an account. Sign-in itself is not built yet.
  Future<String> joinSignedIn(String name) =>
      _join(name, 'Friend', MemberKind.signedIn);

  Future<String> _join(String name, String fallback, MemberKind kind) async {
    final trimmed = name.trim();
    final used = trimmed.isEmpty ? fallback : trimmed;
    await _library.addMember(state!.id, Member(name: used, kind: kind));
    return used;
  }
}
