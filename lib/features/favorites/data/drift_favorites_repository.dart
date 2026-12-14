import 'package:drift/drift.dart';

import '../../../data/database/app_database.dart';
import '../domain/favorites_repository.dart';

class DriftFavoritesRepository implements FavoritesRepository {
  DriftFavoritesRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<Set<int>> watchSongIds() {
    final query = _db.select(_db.favorites)
      ..where((f) => f.entityType.equalsValue(FavoriteType.song));
    return query.watch().map((rows) => {for (final r in rows) r.entityId});
  }

  @override
  Future<void> setSongFavorite(int songId, {required bool isFavorite}) async {
    if (isFavorite) {
      // Liking twice must not fail on the (type, id) unique key.
      await _db.into(_db.favorites).insert(
            FavoritesCompanion.insert(
              entityType: FavoriteType.song,
              entityId: songId,
            ),
            mode: InsertMode.insertOrIgnore,
          );
    } else {
      await (_db.delete(_db.favorites)
            ..where((f) =>
                f.entityType.equalsValue(FavoriteType.song) &
                f.entityId.equals(songId)))
          .go();
    }
  }
}
