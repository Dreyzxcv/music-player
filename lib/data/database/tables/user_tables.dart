import 'package:drift/drift.dart';

import 'enums.dart';
import 'library_tables.dart';

/// Polymorphic (song/album/artist), so no foreign key. The repository
/// removes orphans when the target is deleted.
@DataClassName('Favorite')
class Favorites extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get entityType => textEnum<FavoriteType>()();
  IntColumn get entityId => integer()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
        {entityType, entityId},
      ];
}

@DataClassName('HistoryEntry')
@TableIndex(name: 'idx_history_played_at', columns: {#playedAt})
@TableIndex(name: 'idx_history_song', columns: {#songId})
class ListeningHistory extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get songId =>
      integer().references(Songs, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get playedAt => dateTime()();
  IntColumn get listenedMs => integer()();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();
  TextColumn get sourceType => textEnum<SourceType>()();
}

@DataClassName('QueueEntry')
@TableIndex(name: 'idx_queue_position', columns: {#position})
class PlaybackQueue extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get songId =>
      integer().references(Songs, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  IntColumn get originalPosition => integer()();
  BoolColumn get isCurrent => boolean().withDefault(const Constant(false))();
}

@DataClassName('AppSetting')
class AppSettings extends Table {
  @override
  String get tableName => 'settings';

  TextColumn get settingKey => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {settingKey};
}

/// Pointer only. Credentials live in Secure Storage, never in this table.
@DataClassName('ConnectedAccount')
class ConnectedAccounts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get provider => text().unique()();
  TextColumn get displayName => text().nullable()();
  TextColumn get status => text()();
  TextColumn get secureStorageKey => text()();
  DateTimeColumn get connectedAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('Lyric')
class Lyrics extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get songId => integer()
      .unique()
      .references(Songs, #id, onDelete: KeyAction.cascade)();
  TextColumn get plainText => text().nullable()();
  TextColumn get syncedLrc => text().nullable()();
  TextColumn get provider => text().nullable()();
  BoolColumn get isManual => boolean().withDefault(const Constant(false))();
  DateTimeColumn get fetchedAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('MusicDirectory')
class MusicDirectories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get path => text().unique()();
  BoolColumn get isEnabled => boolean().withDefault(const Constant(true))();
  DateTimeColumn get lastScannedAt => dateTime().nullable()();
  IntColumn get trackCount => integer().withDefault(const Constant(0))();
}