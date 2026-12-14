import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody/data/database/app_database.dart';
import 'package:drift/drift.dart' show Value;

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<int> artist(String name) => db.into(db.artists).insert(
        ArtistsCompanion.insert(
          name: name,
          nameNormalized: name.toLowerCase(),
          sourceType: SourceType.local,
        ),
      );

  Future<int> song(String title, int artistId, {String? path}) =>
      db.into(db.songs).insert(
            SongsCompanion.insert(
              title: title,
              artistId: artistId,
              sourceType: SourceType.local,
              filePath: Value(path),
            ),
          );

  test('foreign keys are enforced', () async {
    await expectLater(song('Orphan', 999), throwsA(isA<Exception>()));
  });

  test('file path must be unique', () async {
    final a = await artist('Test');
    await song('One', a, path: r'C:\music\one.mp3');
    await expectLater(
      song('Two', a, path: r'C:\music\one.mp3'),
      throwsA(isA<Exception>()),
    );
  });

  test('same song can appear twice in a playlist', () async {
    final a = await artist('Test');
    final s = await song('One', a, path: 'a.mp3');
    final p = await db
        .into(db.playlists)
        .insert(PlaylistsCompanion.insert(name: 'Mix'));

    for (final pos in [0, 1]) {
      await db.into(db.playlistTracks).insert(
            PlaylistTracksCompanion.insert(
              playlistId: p,
              songId: s,
              position: pos,
            ),
          );
    }
    expect(await db.select(db.playlistTracks).get(), hasLength(2));
  });

  test('deleting a playlist removes its tracks', () async {
    final a = await artist('Test');
    final s = await song('One', a, path: 'a.mp3');
    final p = await db
        .into(db.playlists)
        .insert(PlaylistsCompanion.insert(name: 'Mix'));
    await db.into(db.playlistTracks).insert(
          PlaylistTracksCompanion.insert(
            playlistId: p,
            songId: s,
            position: 0,
          ),
        );

    await db.delete(db.playlists).go();
    expect(await db.select(db.playlistTracks).get(), isEmpty);
  });
}