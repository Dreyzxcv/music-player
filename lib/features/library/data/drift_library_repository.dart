import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import '../../../data/database/app_database.dart';
import '../domain/library_repository.dart';
import '../domain/library_song.dart';
import '../domain/music_folder.dart';
import '../domain/scanned_track.dart';

class DriftLibraryRepository implements LibraryRepository {
  DriftLibraryRepository(this._db);

  final AppDatabase _db;

  @override
  Future<ImportSummary> importScan({
    required String directory,
    required List<ScannedTrack> tracks,
  }) {
    return _db.transaction(() async {
      final now = DateTime.now();
      final artistIds = <String, int>{};
      final albumIds = <String, int>{};

      // Existing local songs: path -> id.
      final existing = <String, int>{};
      final rows = await (_db.select(_db.songs)
            ..where((s) => s.sourceType.equalsValue(SourceType.local)))
          .get();
      for (final s in rows) {
        final path = s.filePath;
        if (path != null) existing[path] = s.id;
      }

      var added = 0;
      var updated = 0;
      final seen = <String>{};

      for (final t in tracks) {
        seen.add(t.path);
        final artistId = await _artistId(t.artist, artistIds);
        final albumId = t.album == null
            ? null
            : await _albumId(t.album!, artistId, t.year, albumIds);

        final id = existing[t.path];
        if (id == null) {
          await _db.into(_db.songs).insert(
                SongsCompanion.insert(
                  title: t.title,
                  artistId: artistId,
                  sourceType: SourceType.local,
                  filePath: Value(t.path),
                  albumId: Value(albumId),
                  durationMs: Value(t.durationMs),
                  trackNumber: Value(t.trackNumber),
                  genre: Value(t.genre),
                  fileSize: Value(t.fileSize),
                  fileModifiedAt: Value(t.modifiedAt),
                ),
              );
          added++;
        } else {
          await (_db.update(_db.songs)..where((s) => s.id.equals(id))).write(
            SongsCompanion(
              title: Value(t.title),
              artistId: Value(artistId),
              albumId: Value(albumId),
              durationMs: Value(t.durationMs),
              trackNumber: Value(t.trackNumber),
              genre: Value(t.genre),
              fileSize: Value(t.fileSize),
              fileModifiedAt: Value(t.modifiedAt),
              isMissing: const Value(false),
              updatedAt: Value(now),
            ),
          );
          updated++;
        }
      }

      // Flag songs in this folder that were not found anymore.
      var missing = 0;
      for (final entry in existing.entries) {
        if (!seen.contains(entry.key) && p.isWithin(directory, entry.key)) {
          await (_db.update(_db.songs)..where((s) => s.id.equals(entry.value)))
              .write(SongsCompanion(
            isMissing: const Value(true),
            updatedAt: Value(now),
          ));
          missing++;
        }
      }

      await _recordDirectory(directory, tracks.length, now);

      return ImportSummary(added: added, updated: updated, missing: missing);
    });
  }

  @override
  Stream<List<LibrarySong>> watchSongs() {
    final query = _db.select(_db.songs).join([
      innerJoin(_db.artists, _db.artists.id.equalsExp(_db.songs.artistId)),
      leftOuterJoin(_db.albums, _db.albums.id.equalsExp(_db.songs.albumId)),
    ])
      ..orderBy([
        OrderingTerm(expression: _db.songs.title.collate(Collate.noCase)),
      ]);

    return query.watch().map(
          (rows) => [
            for (final row in rows)
              LibrarySong(
                id: row.readTable(_db.songs).id,
                title: row.readTable(_db.songs).title,
                artist: row.readTable(_db.artists).name,
                album: row.readTableOrNull(_db.albums)?.title,
                durationMs: row.readTable(_db.songs).durationMs,
                filePath: row.readTable(_db.songs).filePath,
                isMissing: row.readTable(_db.songs).isMissing,
              ),
          ],
        );
  }

  @override
  Stream<List<MusicFolder>> watchFolders() {
    final query = _db.select(_db.musicDirectories)
      ..orderBy([(d) => OrderingTerm(expression: d.path)]);

    return query.watch().map(
          (rows) => [
            for (final d in rows)
              MusicFolder(
                path: d.path,
                trackCount: d.trackCount,
                lastScannedAt: d.lastScannedAt,
              ),
          ],
        );
  }

  @override
  Future<Set<int>> removeFolder(String path) {
    return _db.transaction(() async {
      final folders = await _db.select(_db.musicDirectories).get();
      final others = [
        for (final d in folders)
          if (d.path != path) d.path,
      ];
      final songs = await (_db.select(_db.songs)
            ..where((s) => s.sourceType.equalsValue(SourceType.local)))
          .get();

      final removed = <int>{};
      for (final s in songs) {
        final file = s.filePath;
        if (file == null || !p.isWithin(path, file)) continue;
        // Folders can overlap; keep songs another folder still covers.
        if (others.any((o) => p.isWithin(o, file))) continue;
        removed.add(s.id);
      }

      for (final id in removed) {
        // Favorites have no foreign key. Everything else cascades.
        await (_db.delete(_db.favorites)
              ..where((f) =>
                  f.entityType.equalsValue(FavoriteType.song) &
                  f.entityId.equals(id)))
            .go();
        await (_db.delete(_db.songs)..where((s) => s.id.equals(id))).go();
      }
      await (_db.delete(_db.musicDirectories)
            ..where((d) => d.path.equals(path)))
          .go();
      await _removeOrphans();
      return removed;
    });
  }

  /// Drops albums and artists that no song uses anymore.
  Future<void> _removeOrphans() async {
    await _db.customUpdate(
      'DELETE FROM albums WHERE id NOT IN '
      '(SELECT album_id FROM songs WHERE album_id IS NOT NULL)',
      updates: {_db.albums},
      updateKind: UpdateKind.delete,
    );
    await _db.customUpdate(
      'DELETE FROM artists WHERE id NOT IN (SELECT artist_id FROM songs) '
      'AND id NOT IN '
      '(SELECT artist_id FROM albums WHERE artist_id IS NOT NULL)',
      updates: {_db.artists},
      updateKind: UpdateKind.delete,
    );
  }

  Future<int> _artistId(String name, Map<String, int> cache) async {
    final normalized = normalizeName(name);
    final cached = cache[normalized];
    if (cached != null) return cached;

    final found = await (_db.select(_db.artists)
          ..where((a) =>
              a.sourceType.equalsValue(SourceType.local) &
              a.nameNormalized.equals(normalized)))
        .getSingleOrNull();

    final id = found?.id ??
        await _db.into(_db.artists).insert(
              ArtistsCompanion.insert(
                name: name.trim(),
                nameNormalized: normalized,
                sourceType: SourceType.local,
              ),
            );
    cache[normalized] = id;
    return id;
  }

  Future<int> _albumId(
    String title,
    int artistId,
    int? year,
    Map<String, int> cache,
  ) async {
    final normalized = normalizeName(title);
    final key = '$artistId|$normalized';
    final cached = cache[key];
    if (cached != null) return cached;

    final found = await (_db.select(_db.albums)
          ..where((a) =>
              a.titleNormalized.equals(normalized) &
              a.artistId.equals(artistId)))
        .getSingleOrNull();

    final id = found?.id ??
        await _db.into(_db.albums).insert(
              AlbumsCompanion.insert(
                title: title.trim(),
                titleNormalized: normalized,
                sourceType: SourceType.local,
                artistId: Value(artistId),
                year: Value(year),
              ),
            );
    cache[key] = id;
    return id;
  }

  Future<void> _recordDirectory(String path, int count, DateTime now) async {
    final found = await (_db.select(_db.musicDirectories)
          ..where((d) => d.path.equals(path)))
        .getSingleOrNull();

    if (found == null) {
      await _db.into(_db.musicDirectories).insert(
            MusicDirectoriesCompanion.insert(
              path: path,
              lastScannedAt: Value(now),
              trackCount: Value(count),
            ),
          );
    } else {
      await (_db.update(_db.musicDirectories)
            ..where((d) => d.id.equals(found.id)))
          .write(MusicDirectoriesCompanion(
        lastScannedAt: Value(now),
        trackCount: Value(count),
      ));
    }
  }
}
