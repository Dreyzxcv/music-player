import '../../library/domain/library_song.dart';

class PlaylistSummary {
  const PlaylistSummary({
    required this.id,
    required this.name,
    required this.trackCount,
    required this.createdAt,
    required this.updatedAt,
    this.description,
  });

  final int id;
  final String name;
  final int trackCount;
  final String? description;
  final DateTime createdAt;
  final DateTime updatedAt;
}

enum PlaylistSort {
  name('Name'),
  newest('Newest'),
  recentlyUpdated('Recently updated'),
  mostSongs('Most songs');

  const PlaylistSort(this.label);
  final String label;
}

/// Returns a sorted copy. Ties fall back to the name.
List<PlaylistSummary> sortPlaylists(
  List<PlaylistSummary> list,
  PlaylistSort sort,
) {
  int byName(PlaylistSummary a, PlaylistSummary b) =>
      a.name.toLowerCase().compareTo(b.name.toLowerCase());

  return [...list]..sort((a, b) {
      final order = switch (sort) {
        PlaylistSort.name => 0,
        PlaylistSort.newest => b.createdAt.compareTo(a.createdAt),
        PlaylistSort.recentlyUpdated => b.updatedAt.compareTo(a.updatedAt),
        PlaylistSort.mostSongs => b.trackCount.compareTo(a.trackCount),
      };
      return order != 0 ? order : byName(a, b);
    });
}

/// One slot in a playlist. The same song can fill several slots, so removal
/// goes by [entryId], not by song id.
class PlaylistEntry {
  const PlaylistEntry({required this.entryId, required this.song});

  final int entryId;
  final LibrarySong song;
}
