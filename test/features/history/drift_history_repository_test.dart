import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody/data/database/app_database.dart';
import 'package:melody/features/history/data/drift_history_repository.dart';
import 'package:melody/features/library/data/drift_library_repository.dart';
import 'package:melody/features/library/domain/scanned_track.dart';
import 'package:path/path.dart' as p;

void main() {
  late AppDatabase db;
  late DriftHistoryRepository repo;
  late int songId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftHistoryRepository(db);
    await DriftLibraryRepository(db).importScan(
      directory: 'music',
      tracks: [
        ScannedTrack(
          path: p.join('music', 'a.mp3'),
          title: 'Song',
          artist: 'Artist',
          durationMs: 1000,
          fileSize: 1,
          modifiedAt: DateTime(2026),
        ),
      ],
    );
    songId = (await db.select(db.songs).getSingle()).id;
  });
  tearDown(() => db.close());

  test('recordPlay stores a local, not yet completed play', () async {
    final at = DateTime(2026, 12, 14, 9);
    final id = await repo.recordPlay(
      songId: songId,
      playedAt: at,
      listenedMs: 30000,
    );

    final row = await db.select(db.listeningHistory).getSingle();
    expect(row.id, id);
    expect(row.songId, songId);
    expect(row.playedAt, at);
    expect(row.listenedMs, 30000);
    expect(row.completed, isFalse);
    expect(row.sourceType, SourceType.local);
  });

  test('updatePlay changes listened time and completion', () async {
    final id = await repo.recordPlay(
      songId: songId,
      playedAt: DateTime(2026, 12, 14, 9),
      listenedMs: 30000,
    );

    await repo.updatePlay(id, listenedMs: 180000, completed: true);

    final row = await db.select(db.listeningHistory).getSingle();
    expect(row.listenedMs, 180000);
    expect(row.completed, isTrue);
  });

  test('history is removed together with its song', () async {
    await repo.recordPlay(
      songId: songId,
      playedAt: DateTime(2026, 12, 14, 9),
      listenedMs: 30000,
    );

    await db.delete(db.songs).go();

    expect(await db.select(db.listeningHistory).get(), isEmpty);
  });

  test('recording a play for an unknown song fails', () async {
    expect(
      () => repo.recordPlay(
        songId: 9999,
        playedAt: DateTime(2026, 12, 14, 9),
        listenedMs: 30000,
      ),
      throwsA(anything),
    );
  });
}