import '../../library/domain/library_song.dart';

class PlaylistSummary {
  const PlaylistSummary({
    required this.id,
    required this.name,
    required this.trackCount,
  });

  final int id;
  final String name;
  final int trackCount;
}

/// One slot in a playlist. The same song can fill several slots, so removal
/// goes by [entryId], not by song id.
class PlaylistEntry {
  const PlaylistEntry({required this.entryId, required this.song});

  final int entryId;
  final LibrarySong song;
}
