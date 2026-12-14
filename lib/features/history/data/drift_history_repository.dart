import 'package:drift/drift.dart';

import '../../../data/database/app_database.dart';
import '../domain/history_repository.dart';

class DriftHistoryRepository implements HistoryRepository {
  DriftHistoryRepository(this._db);

  final AppDatabase _db;

  // Only local tracks are played today. When YouTube Music handoff arrives
  // (Phase 3) the source type becomes a parameter.
  @override
  Future<int> recordPlay({
    required int songId,
    required DateTime playedAt,
    required int listenedMs,
  }) {
    return _db.into(_db.listeningHistory).insert(
          ListeningHistoryCompanion.insert(
            songId: songId,
            playedAt: playedAt,
            listenedMs: listenedMs,
            sourceType: SourceType.local,
          ),
        );
  }

  @override
  Future<void> updatePlay(
    int entryId, {
    required int listenedMs,
    required bool completed,
  }) async {
    await (_db.update(_db.listeningHistory)
          ..where((t) => t.id.equals(entryId)))
        .write(
      ListeningHistoryCompanion(
        listenedMs: Value(listenedMs),
        completed: Value(completed),
      ),
    );
  }
}