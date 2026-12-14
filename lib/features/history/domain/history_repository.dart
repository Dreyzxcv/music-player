class SongPlayStats {
  const SongPlayStats({
    required this.songId,
    required this.plays,
    required this.lastPlayed,
  });

  final int songId;
  final int plays;
  final DateTime lastPlayed;
}

abstract interface class HistoryRepository {
  /// One entry per song that has ever counted as played.
  Stream<List<SongPlayStats>> watchSongStats();

  /// Stores a play and returns its entry id.
  Future<int> recordPlay({
    required int songId,
    required DateTime playedAt,
    required int listenedMs,
  });

  Future<void> updatePlay(
    int entryId, {
    required int listenedMs,
    required bool completed,
  });
}