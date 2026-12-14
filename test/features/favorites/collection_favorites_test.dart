import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody/data/database/app_database.dart';
import 'package:melody/features/favorites/data/drift_favorites_repository.dart';
import 'package:melody/features/library/data/drift_library_repository.dart';
import 'package:melody/features/library/domain/library_collections.dart';
import 'package:melody/features/library/domain/scanned_track.dart';

void main() {
  late AppDatabase db;
  late DriftLibraryRepository library;
  late DriftFavoritesRepository favorites;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    library = DriftLibraryRepository(db);
    favorites = DriftFavoritesRepository(db);
    await library.importFiles([
      ScannedTrack(
        path: 'a.mp3',
        title: 'A',
        artist: 'Artist',
        album: 'Album',
        durationMs: 1000,
        fileSize: 1,
        modifiedAt: DateTime(2026),
      ),
    ]);
  });
  tearDown(() => db.close());

  test('albums and artists are liked separately from songs', () async {
    final songs = await library.watchSongs().first;
    final album = groupSongs(songs, CollectionKind.album).single;
    final id = album.favoriteId(CollectionKind.album)!;

    await favorites.setFavorite(FavoriteType.album, id, isFavorite: true);
    await favorites.setFavorite(FavoriteType.album, id, isFavorite: true);

    expect(await favorites.watchIds(FavoriteType.album).first, {id});
    expect(await favorites.watchIds(FavoriteType.artist).first, isEmpty);
    expect(await favorites.watchSongIds().first, isEmpty);

    await favorites.setFavorite(FavoriteType.album, id, isFavorite: false);
    expect(await favorites.watchIds(FavoriteType.album).first, isEmpty);
  });

  test('removing the last song drops album and artist likes', () async {
    final song = (await library.watchSongs().first).single;
    await favorites.setFavorite(
      FavoriteType.album,
      song.albumId!,
      isFavorite: true,
    );
    await favorites.setFavorite(
      FavoriteType.artist,
      song.artistId!,
      isFavorite: true,
    );

    await library.removeSong(song.id);

    expect(await db.select(db.favorites).get(), isEmpty);
  });
}
