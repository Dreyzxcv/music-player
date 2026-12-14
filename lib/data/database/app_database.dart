import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables/enums.dart';
import 'tables/library_tables.dart';
import 'tables/playlist_tables.dart';
import 'tables/user_tables.dart';

export 'tables/enums.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Artists,
    Albums,
    Songs,
    Playlists,
    PlaylistTracks,
    Favorites,
    ListeningHistory,
    PlaybackQueue,
    AppSettings,
    ConnectedAccounts,
    Lyrics,
    MusicDirectories,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'melody'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        beforeOpen: (details) async {
          // SQLite ignores foreign keys unless this is switched on.
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}