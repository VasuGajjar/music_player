import '../../domain/models/library.dart';
import '../../domain/models/playlist.dart';

/// Brings two versions of a library together. [base] is what both were the last
/// time they were the same, or null if they never were.
///
/// Something only one side has is new if it isn't in [base], and was deleted on
/// the other side if it is. Where both sides changed the same thing, nothing a
/// person added is lost.
Library mergeLibraries({
  required Library? base,
  required Library mine,
  required Library theirs,
}) {
  final before = base ?? const Library();
  final own = base == null ? _withOwnIds(mine.own, theirs.own) : mine.own;
  return Library(
    own: _merge(before.own, own, theirs.own, _combine, newestFirst: true),
    added: _merge(
      before.added,
      mine.added,
      theirs.added,
      (base, mine, theirs) => mine == base ? theirs : mine,
      newestFirst: false,
    ),
    likedTrackIds: {
      for (final id in theirs.likedTrackIds)
        if (mine.likedTrackIds.contains(id) ||
            !before.likedTrackIds.contains(id))
          id,
      ...mine.likedTrackIds.difference(before.likedTrackIds),
    },
  );
}

typedef _Combine =
    Playlist Function(Playlist? base, Playlist mine, Playlist theirs);

List<Playlist> _merge(
  List<Playlist> base,
  List<Playlist> mine,
  List<Playlist> theirs,
  _Combine combine, {
  required bool newestFirst,
}) {
  final baseById = {for (final p in base) p.id: p};
  final mineById = {for (final p in mine) p.id: p};
  final theirIds = {for (final p in theirs) p.id};
  final merged = [
    for (final p in theirs)
      if (mineById[p.id] case final here?)
        combine(baseById[p.id], here, p)
      else if (p != baseById[p.id])
        p,
  ];

  /// Where what is at [index] here goes: above the one it is above now, or else
  /// below the one it is below.
  int placeOf(int index) {
    int find(Playlist here) => merged.indexWhere((p) => p.id == here.id);
    for (final next in mine.skip(index + 1)) {
      if (find(next) case final place when place >= 0) return place;
    }
    for (final previous in mine.take(index).toList().reversed) {
      if (find(previous) case final place when place >= 0) return place + 1;
    }
    return newestFirst ? 0 : merged.length;
  }

  for (var i = mine.length - 1; i >= 0; i--) {
    final p = mine[i];
    // Equal to the base, it was deleted there and not touched here.
    if (theirIds.contains(p.id) || p == baseById[p.id]) continue;
    merged.insert(placeOf(i), p);
  }
  return merged;
}

/// One of the user's playlists, changed on either side or both.
Playlist _combine(Playlist? base, Playlist mine, Playlist theirs) {
  T pick<T>(T Function(Playlist) of) =>
      base != null && of(mine) == of(base) ? of(theirs) : of(mine);
  Set<String> songs(Playlist? playlist) => {
    for (final track in playlist?.tracks ?? const []) track.id,
  };
  final before = songs(base);
  final here = songs(mine);
  final there = songs(theirs);
  return theirs.copyWith(
    name: pick((p) => p.name),
    friendsCanAdd: pick((p) => p.friendsCanAdd),
    requiresSignIn: pick((p) => p.requiresSignIn),
    entries: [
      for (final entry in theirs.entries)
        if (here.contains(entry.track.id) || !before.contains(entry.track.id))
          entry,
      for (final entry in mine.entries)
        if (!there.contains(entry.track.id) && !before.contains(entry.track.id))
          entry,
    ],
  );
}

/// [mine], with new ids for those that share one with a different playlist.
/// Earlier versions of the app made ids from nothing but the name, so two
/// phones can both have a `road-trip`.
List<Playlist> _withOwnIds(List<Playlist> mine, List<Playlist> theirs) {
  final theirsById = {for (final p in theirs) p.id: p};
  final taken = {...theirsById.keys, for (final p in mine) p.id};
  String freeId(String id) {
    var n = 2;
    while (!taken.add('$id-$n')) {
      n++;
    }
    return '$id-$n';
  }

  return [
    for (final p in mine)
      if (theirsById[p.id] case final other? when !_isSame(p, other))
        p.copyWith(id: freeId(p.id))
      else
        p,
  ];
}

bool _isSame(Playlist a, Playlist b) {
  String songs(Playlist p) =>
      [for (final track in p.tracks) track.id].join(',');
  return a.name == b.name && songs(a) == songs(b);
}
