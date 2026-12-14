import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody/data/database/app_database.dart';
import 'package:melody/features/library/data/drift_library_repository.dart';
import 'package:melody/features/library/domain/scanned_track.dart';
import 'package:melody/features/playlists/data/drift_playlists_repository.dart';
import 'package:path/path.dart' as p;

void main() {
  late AppDatabase db;
  late DriftPlaylistsRepository repo;
  late int songId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftPlaylistsRepository(db);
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

  test('create, rename and count', () async {
    final id = await repo.create('  Road trip ');
    await repo.addSong(id, songId);
    await repo.rename(id, 'Chill');

    final list = await repo.watchPlaylists().first;
    expect(list.single.name, 'Chill');
    expect(list.single.trackCount, 1);
  });

  test('removing one of two copies keeps positions contiguous', () async {
    final id = await repo.create('Mix');
    await repo.addSong(id, songId);
    await repo.addSong(id, songId);
    final entries = await repo.watchEntries(id).first;

    await repo.removeEntry(entries.first.entryId);

    final rows = await db.select(db.playlistTracks).get();
    expect(rows.single.id, entries.last.entryId);
    expect(rows.single.position, 0);
  });

  test('deleting a playlist removes its tracks but not the song', () async {
    final id = await repo.create('Mix');
    await repo.addSong(id, songId);

    await repo.delete(id);

    expect(await db.select(db.playlistTracks).get(), isEmpty);
    expect(await db.select(db.songs).get(), hasLength(1));
  });

  test('moveEntry reorders and ignores bad indexes', () async {
    final id = await repo.create('Mix');
    for (var i = 0; i < 3; i++) {
      await repo.addSong(id, songId);
    }
    final before = [
      for (final e in await repo.watchEntries(id).first) e.entryId,
    ];

    await repo.moveEntry(id, 0, 2);
    await repo.moveEntry(id, 0, 9);

    final after = [
      for (final e in await repo.watchEntries(id).first) e.entryId,
    ];
    expect(after, [before[1], before[2], before[0]]);
  });

  test('duplicate copies the description and songs', () async {
    final id = await repo.create('Mix');
    await repo.setDescription(id, '  For studying ');
    await repo.addSong(id, songId);

    final copyId = await repo.duplicate(id);

    final list = await repo.watchPlaylists().first;
    final copy = list.singleWhere((x) => x.id == copyId);
    expect(copy.name, 'Mix (copy)');
    expect(copy.description, 'For studying');
    expect(copy.trackCount, 1);
  });

  test('a blank description clears it', () async {
    final id = await repo.create('Mix');
    await repo.setDescription(id, 'Text');
    await repo.setDescription(id, '   ');

    final list = await repo.watchPlaylists().first;
    expect(list.single.description, null);
  });
}
