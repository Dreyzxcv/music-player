import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody/data/database/app_database.dart';
import 'package:melody/features/favorites/data/drift_favorites_repository.dart';

void main() {
  late AppDatabase db;
  late DriftFavoritesRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftFavoritesRepository(db);
  });
  tearDown(() => db.close());

  test('liking twice stores one row', () async {
    await repo.setSongFavorite(1, isFavorite: true);
    await repo.setSongFavorite(1, isFavorite: true);

    expect(await db.select(db.favorites).get(), hasLength(1));
    expect(await repo.watchSongIds().first, {1});
  });

  test('unliking removes only that song', () async {
    await repo.setSongFavorite(1, isFavorite: true);
    await repo.setSongFavorite(2, isFavorite: true);

    await repo.setSongFavorite(1, isFavorite: false);

    expect(await repo.watchSongIds().first, {2});
  });
}
