import 'dart:async';

import '../../library/domain/library_song.dart';
import '../domain/history_repository.dart';
import '../domain/play_tracker.dart';

class _Session {
  _Session(this.song, this.length, this.startedAt);

  final LibrarySong song;
  final DateTime startedAt;
  Duration length;
  final PlayTracker tracker = PlayTracker();

  /// Set once the play qualified. Resolves to null if saving failed.
  Future<int?>? entry;
}

/// Turns player events into listening-history entries. Has no Flutter or
/// Riverpod dependency so it can be tested directly.
class HistoryRecorder {
  HistoryRecorder(this._repo, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  /// Dropping back to the start after reaching the end means the same track
  /// is playing again (repeat one), which is a new play.
  static const _replayDrop = Duration(seconds: 5);

  final HistoryRepository _repo;
  final DateTime Function() _clock;
  _Session? _session;

  void trackChanged(LibrarySong? song, Duration length) {
    _finish(_session);
    _session = song == null ? null : _Session(song, length, _clock());
  }

  void lengthChanged(Duration length) {
    _session?.length = length;
  }

  void onPosition(Duration position, {required bool playing}) {
    final s = _session;
    if (s == null) return;

    final last = s.tracker.lastPosition;
    if (last != null &&
        s.tracker.reachedEnd(s.length) &&
        position < last - _replayDrop) {
      _finish(s);
      final replay = _Session(s.song, s.length, _clock());
      _session = replay;
      replay.tracker.onPosition(position, playing: playing);
      return;
    }

    s.tracker.onPosition(position, playing: playing);
    if (s.entry == null && s.tracker.isCounted(s.length)) {
      s.entry = _repo
          .recordPlay(
            songId: s.song.id,
            playedAt: s.startedAt,
            listenedMs: s.tracker.listened.inMilliseconds,
          )
          .then<int?>((id) => id, onError: (Object _) => null);
    }
  }

  void dispose() {
    _finish(_session);
    _session = null;
  }

  /// Writes the final listened time and completion flag of a counted play.
  void _finish(_Session? s) {
    final entry = s?.entry;
    if (s == null || entry == null) return;
    final listenedMs = s.tracker.listened.inMilliseconds;
    final completed = s.tracker.reachedEnd(s.length);
    unawaited(entry.then((id) async {
      if (id == null) return;
      try {
        await _repo.updatePlay(id, listenedMs: listenedMs, completed: completed);
      } catch (_) {
        // History is best effort and must never affect playback.
      }
    }));
  }
}