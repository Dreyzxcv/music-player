import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../library/domain/library_song.dart';
import '../domain/audio_engine.dart';
import '../domain/playback_session.dart';
import '../domain/playback_state.dart';
import '../domain/queue_logic.dart';
import '../domain/repeat_mode.dart';
import 'player_providers.dart';
import '../domain/queue_edit.dart';

class PlayerController extends Notifier<PlaybackState> {
  /// "Previous" restarts the current track when it has played longer than this.
  static const restartThreshold = Duration(seconds: 3);

  late AudioEngine _engine;
  late Random _random;
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  /// Incremented on every load so a slow, superseded load is ignored.
  int _loadToken = 0;

  /// Consecutive load failures, stops endless skipping when every file fails.
  int _failures = 0;

  @override
  PlaybackState build() {
    _engine = ref.read(audioEngineProvider);
    _random = ref.read(randomProvider);
    _subscriptions
      ..add(_engine.durationStream.listen(_onDuration))
      ..add(_engine.playingStream.listen(_onPlaying))
      ..add(_engine.completedStream.listen((_) {
        unawaited(_onCompleted());
      }));
    ref.onDispose(() {
      for (final sub in _subscriptions) {
        sub.cancel();
      }
      _subscriptions.clear();
    });
    return const PlaybackState();
  }

  // ---- Public API ---------------------------------------------------------

  /// Replaces the queue with [songs] and starts playing at [startIndex].
  Future<void> playQueue(List<LibrarySong> songs, int startIndex) async {
    if (startIndex < 0 || startIndex >= songs.length) return;

    var queue = List<LibrarySong>.unmodifiable(songs);
    var index = startIndex;
    if (state.shuffle) {
      final shuffled = shuffleQueue(songs, startIndex, _random);
      queue = shuffled.queue;
      index = shuffled.currentIndex ?? 0;
    }

    _failures = 0;
    state = state.copyWith(
      queue: queue,
      originalQueue: List<LibrarySong>.unmodifiable(songs),
      currentIndex: index,
    );
    await _playAt(index);
  }

  /// Brings back a saved session, paused. Does nothing if the user has
  /// already started a queue.
  Future<void> restore(PlaybackSession session) async {
    if (state.queue.isNotEmpty) return;
    final token = ++_loadToken;

    await _engine.setVolume(session.volume);
    if (token != _loadToken) return;

    final index = session.currentIndex;
    final song = index == null || index >= session.queue.length
        ? null
        : session.queue[index];
    state = state.copyWith(
      queue: session.queue,
      originalQueue: session.originalQueue,
      currentIndex: song == null ? null : index,
      shuffle: session.shuffle,
      repeat: session.repeat,
      volume: session.volume,
    );
    if (song == null) return;

    final length = Duration(milliseconds: song.durationMs);
    final path = song.filePath;
    if (song.isMissing || path == null) return;

    state = state.copyWith(status: PlaybackStatus.loading, duration: length);
    // A position at the very end would finish the track immediately.
    final start = length > Duration.zero &&
            session.position >= length - const Duration(seconds: 1)
        ? Duration.zero
        : session.position;
    try {
      await _engine.load(path, start: start);
      if (token != _loadToken) return;
      state = state.copyWith(status: PlaybackStatus.paused);
    } catch (_) {
      if (token != _loadToken) return;
      // Pressing play will retry and report the error.
      state = state.copyWith(status: PlaybackStatus.idle);
    }
  }

  Future<void> togglePlayPause() async {
    switch (state.status) {
      case PlaybackStatus.playing:
        await _engine.pause();
        state = state.copyWith(status: PlaybackStatus.paused);
      case PlaybackStatus.paused:
        await _engine.play();
        state = state.copyWith(status: PlaybackStatus.playing);
      case PlaybackStatus.idle:
      case PlaybackStatus.error:
        final index = state.currentIndex;
        if (index != null) {
          _failures = 0;
          await _playAt(index);
        }
      case PlaybackStatus.loading:
        break;
    }
  }

  Future<void> next() async {
    final index = nextIndex(state.queue, state.currentIndex, state.repeat);
    if (index == null) {
      if (state.currentIndex != null) await _finishQueue();
      return;
    }
    _failures = 0;
    await _playAt(index);
  }

  Future<void> previous() async {
    final current = state.currentIndex;
    if (current == null) return;
    final index = previousIndex(state.queue, current, state.repeat);
    if (_engine.position > restartThreshold ||
        index == null ||
        index == current) {
      await _engine.seek(Duration.zero);
      return;
    }
    _failures = 0;
    await _playAt(index);
  }

  Future<void> seek(Duration position) => _engine.seek(position);

  Future<void> setVolume(double volume) async {
    final v = volume.clamp(0.0, 1.0);
    await _engine.setVolume(v);
    state = state.copyWith(volume: v);
  }

  void toggleShuffle() {
    if (state.shuffle) {
      final restored = indexOfSong(state.originalQueue, state.current);
      state = state.copyWith(
        shuffle: false,
        queue: state.originalQueue,
        currentIndex: restored,
      );
    } else {
      final result = shuffleQueue(state.queue, state.currentIndex, _random);
      state = state.copyWith(
        shuffle: true,
        queue: result.queue,
        currentIndex: result.currentIndex,
      );
    }
  }

  void cycleRepeat() {
    state = state.copyWith(
      repeat: switch (state.repeat) {
        RepeatMode.off => RepeatMode.all,
        RepeatMode.all => RepeatMode.one,
        RepeatMode.one => RepeatMode.off,
      },
    );
  }

    // ---- Queue editing ------------------------------------------------------

  /// Jumps to the track at [index] in the current queue.
  Future<void> playAt(int index) async {
    if (index < 0 || index >= state.queue.length) return;
    _failures = 0;
    await _playAt(index);
  }

  Future<void> removeFromQueue(int index) async {
    if (index < 0 || index >= state.queue.length) return;
    final song = state.queue[index];
    final edit = removeItem(state.queue, state.currentIndex, index);
    final original = removeFirstById(state.originalQueue, song);

    if (!edit.removedCurrent) {
      state = state.copyWith(
        queue: edit.queue,
        originalQueue: original,
        currentIndex: edit.currentIndex,
      );
      return;
    }

    // The playing track was removed: continue with whatever follows it.
    // Starting the search at index - 1 makes nextIndex look at `index` first.
    final target = nextIndex(edit.queue, index - 1, state.repeat);
    if (target == null) {
      _loadToken++;
      await _engine.pause();
      state = state.copyWith(
        queue: edit.queue,
        originalQueue: original,
        status: PlaybackStatus.idle,
        duration: Duration.zero,
        clearCurrentIndex: true,
      );
      return;
    }

    state = state.copyWith(queue: edit.queue, originalQueue: original);
    _failures = 0;
    await _playAt(target);
  }

  /// Drops songs that left the library. Playback stops if the current track
  /// is one of them.
  Future<void> removeSongs(Set<int> ids) async {
    if (!state.queue.any((s) => ids.contains(s.id))) return;

    bool keep(LibrarySong s) => !ids.contains(s.id);
    final queue = List<LibrarySong>.unmodifiable(state.queue.where(keep));
    final original =
        List<LibrarySong>.unmodifiable(state.originalQueue.where(keep));
    final index = state.currentIndex;
    final current = state.current;

    if (index != null && current != null && keep(current)) {
      state = state.copyWith(
        queue: queue,
        originalQueue: original,
        currentIndex: state.queue.take(index).where(keep).length,
      );
      return;
    }

    _loadToken++;
    await _engine.pause();
    state = state.copyWith(
      queue: queue,
      originalQueue: original,
      status: PlaybackStatus.idle,
      duration: Duration.zero,
      clearCurrentIndex: true,
      clearError: true,
    );
  }

  /// [to] is the final index after the move (not Flutter's raw onReorder value).
  void moveInQueue(int from, int to) {
    final n = state.queue.length;
    if (from == to || from < 0 || to < 0 || from >= n || to >= n) return;
    final edit = moveItem(state.queue, state.currentIndex, from, to);
    state = state.copyWith(
      queue: edit.queue,
      // Without shuffle the play order is the original order. With shuffle a
      // manual reorder must not change what "unshuffle" restores.
      originalQueue: state.shuffle ? state.originalQueue : edit.queue,
      currentIndex: edit.currentIndex,
    );
  }

  /// Inserts [song] right after the current track. Starts playing it when the
  /// queue is empty.
  Future<void> playNext(LibrarySong song) async {
    if (state.queue.isEmpty) {
      await playQueue([song], 0);
      return;
    }
    final current = state.currentIndex;
    final edit = insertItem(state.queue, current, (current ?? -1) + 1, song);
    state = state.copyWith(
      queue: edit.queue,
      originalQueue: insertAfterSong(state.originalQueue, state.current, song),
      currentIndex: edit.currentIndex,
    );
  }

  /// Appends [song] to the queue. Starts playing it when the queue is empty.
  Future<void> addToQueue(LibrarySong song) async {
    if (state.queue.isEmpty) {
      await playQueue([song], 0);
      return;
    }
    state = state.copyWith(
      queue: List.unmodifiable([...state.queue, song]),
      originalQueue: List.unmodifiable([...state.originalQueue, song]),
    );
  }

  /// Stops playback and empties the queue. Shuffle, repeat and volume stay.
  Future<void> clearQueue() async {
    _loadToken++;
    await _engine.pause();
    state = PlaybackState(
      repeat: state.repeat,
      shuffle: state.shuffle,
      volume: state.volume,
    );
  }

  // ---- Internals ----------------------------------------------------------

  Future<void> _playAt(int index) async {
    final song = state.queue[index];
    final token = ++_loadToken;

    state = state.copyWith(
      currentIndex: index,
      status: PlaybackStatus.loading,
      duration: Duration(milliseconds: song.durationMs),
      clearError: true,
    );

    try {
      final path = song.filePath;
      if (song.isMissing || path == null) {
        throw StateError('File is missing');
      }
      await _engine.load(path);
      if (token != _loadToken) return;
      await _engine.play();
      _failures = 0;
      state = state.copyWith(status: PlaybackStatus.playing);
    } catch (_) {
      if (token != _loadToken) return;
      _failures++;
      final skipTo = _failures >= state.queue.length
          ? null
          : nextIndex(state.queue, index, state.repeat);
      if (skipTo == null) {
        _failures = 0;
        state = state.copyWith(
          status: PlaybackStatus.error,
          errorMessage: 'Could not play "${song.title}".',
        );
        return;
      }
      await _playAt(skipTo);
    }
  }

  Future<void> _onCompleted() async {
    final index = nextIndex(
      state.queue,
      state.currentIndex,
      state.repeat,
      auto: true,
    );
    if (index == null) {
      await _finishQueue();
    } else {
      _failures = 0;
      await _playAt(index);
    }
  }

  /// Queue ended: stop at the start of the last track so Play restarts it.
  Future<void> _finishQueue() async {
    await _engine.pause();
    await _engine.seek(Duration.zero);
    state = state.copyWith(status: PlaybackStatus.paused);
  }

  void _onDuration(Duration d) {
    if (d > Duration.zero && state.status != PlaybackStatus.idle) {
      state = state.copyWith(duration: d);
    }
  }

  /// Keeps state in sync when the engine pauses or resumes on its own
  /// (for example from Android media buttons in Phase 5).
  void _onPlaying(bool playing) {
    final status = state.status;
    if (status != PlaybackStatus.playing && status != PlaybackStatus.paused) {
      return;
    }
    final synced = playing ? PlaybackStatus.playing : PlaybackStatus.paused;
    if (synced != status) state = state.copyWith(status: synced);
  }
}

final playerControllerProvider =
    NotifierProvider<PlayerController, PlaybackState>(PlayerController.new);