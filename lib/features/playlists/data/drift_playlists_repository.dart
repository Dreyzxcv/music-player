import 'package:drift/drift.dart';

import '../../../data/database/app_database.dart';
import '../../library/domain/library_song.dart';
import '../domain/playlist.dart';
import '../domain/playlists_repository.dart';

class DriftPlaylistsRepository implements PlaylistsRepository {
  DriftPlaylistsRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<PlaylistSummary>> watchPlaylists() {
    final count = _db.playlistTracks.id.count();
    final query = _db.select(_db.playlists).join([
      leftOuterJoin(
        _db.playlistTracks,
        _db.playlistTracks.playlistId.equalsExp(_db.playlists.id),
        useColumns: false,
      ),
    ])
      ..addColumns([count])
      ..groupBy([_db.playlists.id])
      ..orderBy([
        OrderingTerm(expression: _db.playlists.name.collate(Collate.noCase)),
      ]);

    return query.watch().map(
          (rows) => [
            for (final row in rows)
              PlaylistSummary(
                id: row.readTable(_db.playlists).id,
                name: row.readTable(_db.playlists).name,
                trackCount: row.read(count) ?? 0,
                description: row.readTable(_db.playlists).description,
                createdAt: row.readTable(_db.playlists).createdAt,
                updatedAt: row.readTable(_db.playlists).updatedAt,
              ),
          ],
        );
  }

  @override
  Stream<List<PlaylistEntry>> watchEntries(int playlistId) {
    final query = _db.select(_db.playlistTracks).join([
      innerJoin(
        _db.songs,
        _db.songs.id.equalsExp(_db.playlistTracks.songId),
      ),
      innerJoin(_db.artists, _db.artists.id.equalsExp(_db.songs.artistId)),
      leftOuterJoin(_db.albums, _db.albums.id.equalsExp(_db.songs.albumId)),
    ])
      ..where(_db.playlistTracks.playlistId.equals(playlistId))
      ..orderBy([OrderingTerm(expression: _db.playlistTracks.position)]);

    return query.watch().map(
          (rows) => [
            for (final row in rows)
              PlaylistEntry(
                entryId: row.readTable(_db.playlistTracks).id,
                song: LibrarySong(
                  id: row.readTable(_db.songs).id,
                  title: row.readTable(_db.songs).title,
                  artist: row.readTable(_db.artists).name,
                  album: row.readTableOrNull(_db.albums)?.title,
                  durationMs: row.readTable(_db.songs).durationMs,
                  filePath: row.readTable(_db.songs).filePath,
                  isMissing: row.readTable(_db.songs).isMissing,
                ),
              ),
          ],
        );
  }

  @override
  Future<int> create(String name) => _db
      .into(_db.playlists)
      .insert(PlaylistsCompanion.insert(name: name.trim()));

  @override
  Future<void> rename(int playlistId, String name) async {
    await (_db.update(_db.playlists)..where((p) => p.id.equals(playlistId)))
        .write(PlaylistsCompanion(
      name: Value(name.trim()),
      updatedAt: Value(DateTime.now()),
    ));
  }

  // Tracks go with it through the ON DELETE CASCADE foreign key.
  @override
  Future<void> delete(int playlistId) async {
    await (_db.delete(_db.playlists)..where((p) => p.id.equals(playlistId)))
        .go();
  }

  @override
  Future<void> setDescription(int playlistId, String description) async {
    final text = description.trim();
    await (_db.update(_db.playlists)..where((p) => p.id.equals(playlistId)))
        .write(PlaylistsCompanion(
      description: Value(text.isEmpty ? null : text),
      updatedAt: Value(DateTime.now()),
    ));
  }

  @override
  Future<int> duplicate(int playlistId) {
    return _db.transaction(() async {
      final source = await (_db.select(_db.playlists)
            ..where((p) => p.id.equals(playlistId)))
          .getSingle();
      final copyId = await _db.into(_db.playlists).insert(
            PlaylistsCompanion.insert(
              name: '${source.name} (copy)',
              description: Value(source.description),
            ),
          );
      for (final t in await _ordered(playlistId)) {
        await _db.into(_db.playlistTracks).insert(
              PlaylistTracksCompanion.insert(
                playlistId: copyId,
                songId: t.songId,
                position: t.position,
              ),
            );
      }
      return copyId;
    });
  }

  @override
  Future<void> moveEntry(int playlistId, int from, int to) {
    return _db.transaction(() async {
      final rows = await _ordered(playlistId);
      if (from == to ||
          from < 0 ||
          to < 0 ||
          from >= rows.length ||
          to >= rows.length) {
        return;
      }
      rows.insert(to, rows.removeAt(from));
      await _renumber(rows);
      await _touch(playlistId);
    });
  }

  @override
  Future<void> addSong(int playlistId, int songId) {
    return _db.transaction(() async {
      final rows = await _ordered(playlistId);
      await _db.into(_db.playlistTracks).insert(
            PlaylistTracksCompanion.insert(
              playlistId: playlistId,
              songId: songId,
              position: rows.isEmpty ? 0 : rows.last.position + 1,
            ),
          );
      await _touch(playlistId);
    });
  }

  @override
  Future<void> removeEntry(int entryId) {
    return _db.transaction(() async {
      final entry = await (_db.select(_db.playlistTracks)
            ..where((t) => t.id.equals(entryId)))
          .getSingleOrNull();
      if (entry == null) return;
      await (_db.delete(_db.playlistTracks)
            ..where((t) => t.id.equals(entryId)))
          .go();

      // Keep positions contiguous.
      await _renumber(await _ordered(entry.playlistId));
      await _touch(entry.playlistId);
    });
  }

  Future<void> _renumber(List<PlaylistTrack> rows) async {
    for (var i = 0; i < rows.length; i++) {
      if (rows[i].position == i) continue;
      await (_db.update(_db.playlistTracks)
            ..where((t) => t.id.equals(rows[i].id)))
          .write(PlaylistTracksCompanion(position: Value(i)));
    }
  }

  Future<void> _touch(int playlistId) async {
    await (_db.update(_db.playlists)..where((p) => p.id.equals(playlistId)))
        .write(PlaylistsCompanion(updatedAt: Value(DateTime.now())));
  }

  Future<List<PlaylistTrack>> _ordered(int playlistId) =>
      (_db.select(_db.playlistTracks)
            ..where((t) => t.playlistId.equals(playlistId))
            ..orderBy([(t) => OrderingTerm(expression: t.position)]))
          .get();
}
