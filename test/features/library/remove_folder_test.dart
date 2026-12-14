import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody/data/database/app_database.dart';
import 'package:melody/features/favorites/data/drift_favorites_repository.dart';
import 'package:melody/features/library/data/drift_library_repository.dart';
import 'package:melody/features/library/domain/scanned_track.dart';
import 'package:path/path.dart' as p;

ScannedTrack track(String folder, String name) => ScannedTrack(
      path: p.join(folder, '$name.mp3'),
      title: name,
      artist: 'Artist $name',
      durationMs: 1000,
      fileSize: 1,
      modifiedAt: DateTime(2026),
    );

void main() {
  late AppDatabase db;
  late DriftLibraryRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftLibraryRepository(db);
  });
  tearDown(() => db.close());

  test('removes only that folder, its likes and unused artists', () async {
    await repo.importScan(directory: 'rock', tracks: [track('rock', 'a')]);
    await repo.importScan(directory: 'pop', tracks: [track('pop', 'b')]);
    final favorites = DriftFavoritesRepository(db);
    final songs = await repo.watchSongs().first;
    for (final s in songs) {
      await favorites.setSongFavorite(s.id, isFavorite: true);
    }
    final a = songs.firstWhere((s) => s.title == 'a');
    final b = songs.firstWhere((s) => s.title == 'b');

    final removed = await repo.removeFolder('rock');

    expect(removed, {a.id});
    expect([for (final s in await repo.watchSongs().first) s.id], [b.id]);
    expect(await favorites.watchSongIds().first, {b.id});
    expect((await db.select(db.artists).get()).single.name, 'Artist b');
    expect((await repo.watchFolders().first).single.path, 'pop');
  });
}
