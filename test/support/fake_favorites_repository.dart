import 'dart:async';

import 'package:melody/data/database/tables/enums.dart';
import 'package:melody/features/favorites/domain/favorites_repository.dart';

class FakeFavoritesRepository implements FavoritesRepository {
  final ids = <int>{};
  final others = <(FavoriteType, int)>{};
  final _changes = StreamController<Set<int>>.broadcast();

  @override
  Stream<Set<int>> watchSongIds() => Stream.multi((listener) {
        listener.add({...ids});
        final sub = _changes.stream.listen(listener.add);
        listener.onCancel = sub.cancel;
      });

  @override
  Future<void> setSongFavorite(int songId, {required bool isFavorite}) async {
    isFavorite ? ids.add(songId) : ids.remove(songId);
    _changes.add({...ids});
  }

  @override
  Stream<Set<int>> watchIds(FavoriteType type) => type == FavoriteType.song
      ? watchSongIds()
      : Stream.value({
          for (final (t, id) in others)
            if (t == type) id,
        });

  @override
  Future<void> setFavorite(
    FavoriteType type,
    int id, {
    required bool isFavorite,
  }) async {
    if (type == FavoriteType.song) {
      return setSongFavorite(id, isFavorite: isFavorite);
    }
    isFavorite ? others.add((type, id)) : others.remove((type, id));
  }
}
