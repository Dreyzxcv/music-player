import 'package:drift/drift.dart';

import 'enums.dart';

@DataClassName('Artist')
class Artists extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get nameNormalized => text()();
  TextColumn get sourceType => textEnum<SourceType>()();
  TextColumn get externalId => text().nullable()();
  TextColumn get artworkRef => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
        {sourceType, nameNormalized},
        {sourceType, externalId},
      ];
}

@DataClassName('Album')
class Albums extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get titleNormalized => text()();
  IntColumn get artistId => integer()
      .nullable()
      .references(Artists, #id, onDelete: KeyAction.setNull)();
  IntColumn get year => integer().nullable()();
  TextColumn get sourceType => textEnum<SourceType>()();
  TextColumn get externalId => text().nullable()();
  TextColumn get artworkRef => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
        {titleNormalized, artistId},
        {sourceType, externalId},
      ];
}

@DataClassName('Song')
@TableIndex(name: 'idx_songs_title', columns: {#title})
@TableIndex(name: 'idx_songs_artist', columns: {#artistId})
@TableIndex(name: 'idx_songs_album', columns: {#albumId})
@TableIndex(name: 'idx_songs_date_added', columns: {#dateAdded})
class Songs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  IntColumn get artistId => integer().references(Artists, #id)();
  IntColumn get albumId => integer()
      .nullable()
      .references(Albums, #id, onDelete: KeyAction.setNull)();
  TextColumn get sourceType => textEnum<SourceType>()();
  TextColumn get externalId => text().nullable()();
  TextColumn get filePath => text().nullable()();
  TextColumn get artworkRef => text().nullable()();
  IntColumn get durationMs => integer().withDefault(const Constant(0))();
  IntColumn get trackNumber => integer().nullable()();
  IntColumn get discNumber => integer().nullable()();
  TextColumn get genre => text().nullable()();
  IntColumn get fileSize => integer().nullable()();
  DateTimeColumn get fileModifiedAt => dateTime().nullable()();
  BoolColumn get isMissing => boolean().withDefault(const Constant(false))();
  DateTimeColumn get dateAdded => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
        {filePath},
        {sourceType, externalId},
      ];
}