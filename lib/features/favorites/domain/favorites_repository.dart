import '../../../data/database/tables/enums.dart';

abstract class FavoritesRepository {
  /// IDs of all liked songs. Emits again whenever a like changes.
  Stream<Set<int>> watchSongIds();

  Future<void> setSongFavorite(int songId, {required bool isFavorite});

  /// IDs of the liked entries of one kind.
  Stream<Set<int>> watchIds(FavoriteType type);

  Future<void> setFavorite(
    FavoriteType type,
    int id, {
    required bool isFavorite,
  });
}
