import '../../../data/database/tables/enums.dart';
import '../../history/domain/history_repository.dart';
import 'library_song.dart';

enum CollectionKind {
  album('albums', FavoriteType.album),
  artist('artists', FavoriteType.artist),
  genre('genres', null);

  const CollectionKind(this.plural, this.favoriteType);
  final String plural;

  /// Null when this kind cannot be liked.
  final FavoriteType? favoriteType;
}

/// An album, artist or genre with its songs.
class SongCollection {
  const SongCollection({
    required this.key,
    required this.title,
    required this.songs,
    this.subtitle,
  });

  /// Stable identity, so an open screen survives library updates.
  final String key;
  final String title;
  final String? subtitle;
  final List<LibrarySong> songs;

  /// Database id used to like an album or artist. Genres cannot be liked.
  int? favoriteId(CollectionKind kind) => songs.isEmpty
      ? null
      : switch (kind) {
          CollectionKind.album => songs.first.albumId,
          CollectionKind.artist => songs.first.artistId,
          CollectionKind.genre => null,
        };

  String? get artworkPath {
    for (final s in songs) {
      if (s.artworkPath != null) return s.artworkPath;
    }
    return null;
  }
}

String songCount(int n) => n == 1 ? '1 song' : '$n songs';

/// Songs without the property (no album, no genre) are left out.
List<SongCollection> groupSongs(
  List<LibrarySong> songs,
  CollectionKind kind,
) {
  final groups = <String, List<LibrarySong>>{};
  for (final s in songs) {
    final name = _nameOf(s, kind);
    if (name == null) continue;
    // Two artists can each have an album with the same title.
    final key = kind == CollectionKind.album
        ? '${s.artist}\u0000$name'.toLowerCase()
        : name.toLowerCase();
    (groups[key] ??= []).add(s);
  }

  final result = [
    for (final e in groups.entries)
      SongCollection(
        key: e.key,
        title: _nameOf(e.value.first, kind)!,
        subtitle: kind == CollectionKind.album
            ? e.value.first.artist
            : songCount(e.value.length),
        songs: kind == CollectionKind.album
            ? ([...e.value]..sort(_byTrack))
            : e.value,
      ),
  ];
  return result
    ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
}

String? _nameOf(LibrarySong s, CollectionKind kind) => switch (kind) {
      CollectionKind.album => s.album,
      CollectionKind.artist => s.artist,
      CollectionKind.genre => s.genre,
    };

/// Untagged tracks go last, ordered by title.
int _byTrack(LibrarySong a, LibrarySong b) {
  final order = (a.trackNumber ?? 9999).compareTo(b.trackNumber ?? 9999);
  if (order != 0) return order;
  return a.title.toLowerCase().compareTo(b.title.toLowerCase());
}

List<LibrarySong> recentlyAdded(List<LibrarySong> songs, {int limit = 100}) {
  final epoch = DateTime.fromMillisecondsSinceEpoch(0);
  final sorted = [...songs]..sort((a, b) {
      final order = (b.dateAdded ?? epoch).compareTo(a.dateAdded ?? epoch);
      return order != 0 ? order : b.id.compareTo(a.id);
    });
  return sorted.take(limit).toList();
}

List<LibrarySong> recentlyPlayed(
  List<LibrarySong> songs,
  List<SongPlayStats> stats, {
  int limit = 100,
}) {
  final byId = {for (final s in songs) s.id: s};
  final sorted = [...stats]
    ..sort((a, b) => b.lastPlayed.compareTo(a.lastPlayed));
  return [for (final s in sorted) ?byId[s.songId]].take(limit).toList();
}

List<LibrarySong> mostPlayed(
  List<LibrarySong> songs,
  List<SongPlayStats> stats, {
  int limit = 100,
}) {
  final byId = {for (final s in songs) s.id: s};
  final sorted = [...stats]..sort((a, b) {
      final order = b.plays.compareTo(a.plays);
      return order != 0 ? order : b.lastPlayed.compareTo(a.lastPlayed);
    });
  return [for (final s in sorted) ?byId[s.songId]].take(limit).toList();
}

/// Artists with the most plays first. Artists never played are left out.
List<SongCollection> topArtists(
  List<LibrarySong> songs,
  List<SongPlayStats> stats, {
  int limit = 8,
}) {
  final plays = {for (final s in stats) s.songId: s.plays};
  int total(SongCollection c) =>
      c.songs.fold(0, (sum, s) => sum + (plays[s.id] ?? 0));
  final played = groupSongs(songs, CollectionKind.artist)
      .where((c) => total(c) > 0)
      .toList()
    ..sort((a, b) => total(b).compareTo(total(a)));
  return played.take(limit).toList();
}

/// Every word of [query] must appear in the title, artist, album or genre.
List<LibrarySong> searchSongs(List<LibrarySong> songs, String query) {
  final words = _words(query);
  if (words.isEmpty) return const [];
  return [
    for (final s in songs)
      if (_containsAll(
        '${s.title} ${s.artist} ${s.album ?? ''} ${s.genre ?? ''}',
        words,
      ))
        s,
  ];
}

bool matchesQuery(String text, String query) {
  final words = _words(query);
  return words.isNotEmpty && _containsAll(text, words);
}

List<String> _words(String query) =>
    query.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();

bool _containsAll(String text, List<String> words) {
  final lower = text.toLowerCase();
  return words.every(lower.contains);
}
