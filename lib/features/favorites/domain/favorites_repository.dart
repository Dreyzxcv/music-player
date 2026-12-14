abstract class FavoritesRepository {
  /// IDs of all liked songs. Emits again whenever a like changes.
  Stream<Set<int>> watchSongIds();

  Future<void> setSongFavorite(int songId, {required bool isFavorite});
}
