import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody/data/database/app_database.dart';
import 'package:melody/features/history/data/drift_history_repository.dart';
import 'package:melody/features/library/data/drift_library_repository.dart';
import 'package:melody/features/library/domain/scanned_track.dart';
import 'package:path/path.dart' as p;

ScannedTrack track(String path) => ScannedTrack(
      path: path,
      title: p.basenameWithoutExtension(path),
      artist: 'Artist',
      durationMs: 1000,
      fileSize: 1,
      modifiedAt: DateTime(2026),
      artworkPath: 'cover',
    );

void main() {
  late AppDatabase db;
  late DriftLibraryRepository repo;
  final loose = p.join('downloads', 'a.mp3');

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftLibraryRepository(db);
  });
  tearDown(() => db.close());

  test('imports files once, without recording a folder', () async {
    await repo.importFiles([track(loose)]);
    final again = await repo.importFiles([track(loose)]);

    expect(again.added, 0);
    expect((await repo.watchSongs().first).single.artworkPath, 'cover');
    expect(await repo.watchFolders().first, isEmpty);
  });

  test('flags loose files that disappeared, and recovers them', () async {
    await repo.importFiles([track(loose)]);

    expect(await repo.refreshLooseFiles(exists: (_) => false), 1);
    expect((await repo.watchSongs().first).single.isMissing, isTrue);

    expect(await repo.refreshLooseFiles(exists: (_) => true), 0);
    expect((await repo.watchSongs().first).single.isMissing, isFalse);
  });

  test('removing a song clears it and its unused artist', () async {
    await repo.importFiles([track(loose)]);
    final id = (await repo.watchSongs().first).single.id;

    await repo.removeSong(id);

    expect(await repo.watchSongs().first, isEmpty);
    expect(await db.select(db.artists).get(), isEmpty);
  });

  test('play stats count plays per song', () async {
    await repo.importFiles([track(loose)]);
    final id = (await repo.watchSongs().first).single.id;
    final history = DriftHistoryRepository(db);
    for (final day in [1, 3, 2]) {
      await history.recordPlay(
        songId: id,
        playedAt: DateTime(2026, 1, day),
        listenedMs: 30000,
      );
    }

    final stats = (await history.watchSongStats().first).single;

    expect(stats.plays, 3);
    expect(stats.lastPlayed, DateTime(2026, 1, 3));
  });
}
