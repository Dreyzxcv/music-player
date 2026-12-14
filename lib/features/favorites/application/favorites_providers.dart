import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database/database_provider.dart';
import '../../../data/database/tables/enums.dart';
import '../data/drift_favorites_repository.dart';
import '../domain/favorites_repository.dart';

final favoritesRepositoryProvider = Provider<FavoritesRepository>(
  (ref) => DriftFavoritesRepository(ref.watch(databaseProvider)),
);

final favoriteSongIdsProvider = StreamProvider<Set<int>>(
  (ref) => ref.watch(favoritesRepositoryProvider).watchSongIds(),
);

/// Liked albums or artists.
final favoriteIdsProvider = StreamProvider.family<Set<int>, FavoriteType>(
  (ref, type) => ref.watch(favoritesRepositoryProvider).watchIds(type),
);
