import 'package:drift/drift.dart';

import '../../../data/database/app_database.dart';
import '../domain/favorites_repository.dart';

class DriftFavoritesRepository implements FavoritesRepository {
  DriftFavoritesRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<Set<int>> watchSongIds() => watchIds(FavoriteType.song);

  @override
  Future<void> setSongFavorite(int songId, {required bool isFavorite}) =>
      setFavorite(FavoriteType.song, songId, isFavorite: isFavorite);

  @override
  Stream<Set<int>> watchIds(FavoriteType type) {
    final query = _db.select(_db.favorites)
      ..where((f) => f.entityType.equalsValue(type));
    return query.watch().map((rows) => {for (final r in rows) r.entityId});
  }

  @override
  Future<void> setFavorite(
    FavoriteType type,
    int id, {
    required bool isFavorite,
  }) async {
    if (isFavorite) {
      // Liking twice must not fail on the (type, id) unique key.
      await _db.into(_db.favorites).insert(
            FavoritesCompanion.insert(entityType: type, entityId: id),
            mode: InsertMode.insertOrIgnore,
          );
    } else {
      await (_db.delete(_db.favorites)
            ..where(
              (f) => f.entityType.equalsValue(type) & f.entityId.equals(id),
            ))
          .go();
    }
  }
}
