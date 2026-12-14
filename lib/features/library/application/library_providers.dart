import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database/database_provider.dart';
import '../data/drift_library_repository.dart';
import '../domain/library_repository.dart';
import '../domain/library_song.dart';

final libraryRepositoryProvider = Provider<LibraryRepository>(
  (ref) => DriftLibraryRepository(ref.watch(databaseProvider)),
);

final songsProvider = StreamProvider<List<LibrarySong>>(
  (ref) => ref.watch(libraryRepositoryProvider).watchSongs(),
);