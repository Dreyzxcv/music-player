import 'package:flutter_test/flutter_test.dart';
import 'package:melody/features/playlists/domain/playlist.dart';

PlaylistSummary playlist(int id, String name, int count, int day) =>
    PlaylistSummary(
      id: id,
      name: name,
      trackCount: count,
      createdAt: DateTime(2026, 1, day),
      updatedAt: DateTime(2026, 2, 10 - day),
    );

void main() {
  final list = [
    playlist(1, 'beta', 5, 1),
    playlist(2, 'Alpha', 1, 2),
    playlist(3, 'gamma', 5, 3),
  ];

  List<int> ids(PlaylistSort sort) =>
      [for (final p in sortPlaylists(list, sort)) p.id];

  test('sorts by each option, name breaking ties', () {
    expect(ids(PlaylistSort.name), [2, 1, 3]);
    expect(ids(PlaylistSort.newest), [3, 2, 1]);
    expect(ids(PlaylistSort.recentlyUpdated), [1, 2, 3]);
    expect(ids(PlaylistSort.mostSongs), [1, 3, 2]);
  });
}
