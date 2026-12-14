import 'dart:async';

import 'package:melody/features/favorites/domain/favorites_repository.dart';

class FakeFavoritesRepository implements FavoritesRepository {
  final ids = <int>{};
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
}
