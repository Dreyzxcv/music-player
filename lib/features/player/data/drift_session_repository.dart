import 'package:drift/drift.dart';

import '../../../data/database/app_database.dart';
import '../../library/domain/library_song.dart';
import '../domain/playback_session.dart';
import '../domain/repeat_mode.dart';
import '../domain/session_repository.dart';

class DriftSessionRepository implements SessionRepository {
  DriftSessionRepository(this._db);

  final AppDatabase _db;

  static const _position = 'playback.positionMs';
  static const _shuffle = 'playback.shuffle';
  static const _repeat = 'playback.repeat';
  static const _volume = 'playback.volume';

  @override
  Future<PlaybackSession> load() async {
    final rows = await (_db.select(_db.playbackQueue).join([
      innerJoin(_db.songs, _db.songs.id.equalsExp(_db.playbackQueue.songId)),
      innerJoin(_db.artists, _db.artists.id.equalsExp(_db.songs.artistId)),
      leftOuterJoin(_db.albums, _db.albums.id.equalsExp(_db.songs.albumId)),
    ])
          ..orderBy([OrderingTerm(expression: _db.playbackQueue.position)]))
        .get();

    final queue = <LibrarySong>[];
    final original = <(int, LibrarySong)>[];
    int? currentIndex;

    for (final row in rows) {
      final entry = row.readTable(_db.playbackQueue);
      final s = row.readTable(_db.songs);
      final song = LibrarySong(
        id: s.id,
        title: s.title,
        artist: row.readTable(_db.artists).name,
        album: row.readTableOrNull(_db.albums)?.title,
        durationMs: s.durationMs,
        filePath: s.filePath,
        isMissing: s.isMissing,
      );
      if (entry.isCurrent) currentIndex = queue.length;
      queue.add(song);
      original.add((entry.originalPosition, song));
    }
    original.sort((a, b) => a.$1.compareTo(b.$1));

    final settings = {
      for (final s in await _db.select(_db.appSettings).get())
        s.settingKey: s.value,
    };

    return PlaybackSession(
      queue: List.unmodifiable(queue),
      originalQueue: List.unmodifiable([for (final e in original) e.$2]),
      currentIndex: currentIndex,
      position: Duration(
        milliseconds: int.tryParse(settings[_position] ?? '') ?? 0,
      ),
      shuffle: settings[_shuffle] == 'true',
      repeat: RepeatMode.values.asNameMap()[settings[_repeat]] ??
          RepeatMode.off,
      volume: (double.tryParse(settings[_volume] ?? '') ?? 1.0)
          .clamp(0.0, 1.0)
          .toDouble(),
    );
  }

  @override
  Future<void> saveQueue({
    required List<LibrarySong> queue,
    required List<LibrarySong> originalQueue,
    required int? currentIndex,
  }) {
    // The same song can be queued twice, so hand out original slots in order.
    final slots = <int, List<int>>{};
    for (var i = 0; i < originalQueue.length; i++) {
      slots.putIfAbsent(originalQueue[i].id, () => []).add(i);
    }

    return _db.transaction(() async {
      await _db.delete(_db.playbackQueue).go();
      for (var i = 0; i < queue.length; i++) {
        final free = slots[queue[i].id];
        await _db.into(_db.playbackQueue).insert(
              PlaybackQueueCompanion.insert(
                songId: queue[i].id,
                position: i,
                originalPosition:
                    free == null || free.isEmpty ? i : free.removeAt(0),
                isCurrent: Value(i == currentIndex),
              ),
            );
      }
    });
  }

  @override
  Future<void> saveSettings({
    required Duration position,
    required bool shuffle,
    required RepeatMode repeat,
    required double volume,
  }) {
    final values = {
      _position: '${position.inMilliseconds}',
      _shuffle: '$shuffle',
      _repeat: repeat.name,
      _volume: '$volume',
    };

    return _db.transaction(() async {
      for (final e in values.entries) {
        await _db.into(_db.appSettings).insertOnConflictUpdate(
              AppSettingsCompanion.insert(settingKey: e.key, value: e.value),
            );
      }
    });
  }
}
