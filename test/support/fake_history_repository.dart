import 'package:melody/features/history/domain/history_repository.dart';

class FakePlay {
  FakePlay(this.songId, this.playedAt, this.listenedMs);

  final int songId;
  final DateTime playedAt;
  int listenedMs;
  bool completed = false;
}

class FakeHistoryRepository implements HistoryRepository {
  final plays = <FakePlay>[];
  bool failRecord = false;

  @override
  Stream<List<SongPlayStats>> watchSongStats() => Stream.value(const []);

  @override
  Future<int> recordPlay({
    required int songId,
    required DateTime playedAt,
    required int listenedMs,
  }) async {
    if (failRecord) throw StateError('database unavailable');
    plays.add(FakePlay(songId, playedAt, listenedMs));
    return plays.length - 1;
  }

  @override
  Future<void> updatePlay(
    int entryId, {
    required int listenedMs,
    required bool completed,
  }) async {
    plays[entryId]
      ..listenedMs = listenedMs
      ..completed = completed;
  }
}