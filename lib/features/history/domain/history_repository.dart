abstract interface class HistoryRepository {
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