import 'package:flutter_test/flutter_test.dart';
import 'package:melody/features/history/domain/history_repository.dart';
import 'package:melody/features/library/domain/library_collections.dart';
import 'package:melody/features/library/domain/library_song.dart';

LibrarySong song(
  int id, {
  String title = 'Song',
  String artist = 'Artist',
  String? album,
  int? trackNumber,
}) =>
    LibrarySong(
      id: id,
      title: title,
      artist: artist,
      album: album,
      trackNumber: trackNumber,
      durationMs: 1000,
      isMissing: false,
      dateAdded: DateTime(2026, 1, id),
    );

void main() {
  test('albums are split by artist and ordered by track number', () {
    final albums = groupSongs(
      [
        song(1, album: 'Hits', artist: 'A', trackNumber: 2),
        song(2, album: 'Hits', artist: 'A', trackNumber: 1),
        song(3, album: 'Hits', artist: 'B'),
        song(4),
      ],
      CollectionKind.album,
    );

    expect(albums, hasLength(2));
    final a = albums.firstWhere((c) => c.subtitle == 'A');
    expect([for (final s in a.songs) s.id], [2, 1]);
  });

  test('recently added and played are newest first', () {
    final songs = [song(1), song(2), song(3)];
    final stats = [
      SongPlayStats(songId: 1, plays: 5, lastPlayed: DateTime(2026, 1, 1)),
      SongPlayStats(songId: 3, plays: 1, lastPlayed: DateTime(2026, 1, 2)),
      SongPlayStats(songId: 99, plays: 9, lastPlayed: DateTime(2026, 1, 3)),
    ];

    expect([for (final s in recentlyAdded(songs)) s.id], [3, 2, 1]);
    expect([for (final s in recentlyPlayed(songs, stats)) s.id], [3, 1]);
    expect([for (final s in mostPlayed(songs, stats)) s.id], [1, 3]);
  });

  test('search needs every word, ignoring case', () {
    final songs = [
      song(1, title: 'Blue Sky', artist: 'Ana'),
      song(2, title: 'Blue Sea', artist: 'Ben'),
    ];

    expect([for (final s in searchSongs(songs, 'BLUE ana')) s.id], [1]);
    expect(searchSongs(songs, '   '), isEmpty);
  });
}
