import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database/database_provider.dart';
import '../data/drift_playlists_repository.dart';
import '../domain/playlist.dart';
import '../domain/playlists_repository.dart';

final playlistsRepositoryProvider = Provider<PlaylistsRepository>(
  (ref) => DriftPlaylistsRepository(ref.watch(databaseProvider)),
);

final playlistsProvider = StreamProvider<List<PlaylistSummary>>(
  (ref) => ref.watch(playlistsRepositoryProvider).watchPlaylists(),
);

final playlistEntriesProvider =
    StreamProvider.autoDispose.family<List<PlaylistEntry>, int>(
  (ref, id) => ref.watch(playlistsRepositoryProvider).watchEntries(id),
);
