import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database/database_provider.dart';
import '../data/drift_session_repository.dart';
import '../domain/playback_state.dart';
import '../domain/session_repository.dart';
import 'player_controller.dart';
import 'player_providers.dart';

final sessionRepositoryProvider = Provider<SessionRepository>(
  (ref) => DriftSessionRepository(ref.watch(databaseProvider)),
);

/// Restores the last session, then keeps it saved. Must be listened to (not
/// just read) at startup, see main.dart.
final sessionKeeperProvider = Provider<SessionKeeper>((ref) {
  final keeper = SessionKeeper(ref);

  ref.listen(
    playerControllerProvider.select(
      (s) => (s.queue, s.originalQueue, s.currentIndex),
    ),
    (previous, next) {
      final before = previous == null ? null : _songId(previous.$1, previous.$3);
      keeper.queueChanged(songChanged: before != _songId(next.$1, next.$3));
    },
  );
  ref.listen(
    playerControllerProvider.select(
      (s) => (s.status, s.shuffle, s.repeat, s.volume),
    ),
    (_, _) => keeper.settingsChanged(),
  );
  ref.listen(positionProvider, (_, next) {
    final position = next.value;
    if (position != null) keeper.positionChanged(position);
  });

  keeper.restored = keeper.restore();
  return keeper;
});

int? _songId(List<dynamic> queue, int? index) =>
    index == null || index >= queue.length ? null : queue[index].id as int;

class SessionKeeper {
  SessionKeeper(this._ref);

  /// How far playback moves before the position is written again.
  static const _step = Duration(seconds: 5);

  final Ref _ref;
  late final Future<void> restored;

  /// Nothing is written until the old session has been read back, so a
  /// half-restored player cannot overwrite it.
  bool _ready = false;
  Duration _savedPosition = Duration.zero;
  Future<void> _pending = Future.value();

  PlaybackState get _state => _ref.read(playerControllerProvider);

  Future<void> restore() async {
    try {
      final session = await _ref.read(sessionRepositoryProvider).load();
      _savedPosition = session.position;
      await _ref.read(playerControllerProvider.notifier).restore(session);
    } catch (_) {
      // A broken session must never stop the app from starting.
    }
    _ready = true;
    queueChanged(songChanged: false);
    settingsChanged();
  }

  void queueChanged({required bool songChanged}) {
    if (!_ready) return;
    final s = _state;
    final repo = _ref.read(sessionRepositoryProvider);
    _write(() => repo.saveQueue(
          queue: s.queue,
          originalQueue: s.originalQueue,
          currentIndex: s.currentIndex,
        ));
    if (songChanged) _saveSettings(Duration.zero);
  }

  void settingsChanged() {
    // While a track loads the engine still reports the previous position.
    if (!_ready || _state.status == PlaybackStatus.loading) return;
    final status = _state.status;
    _saveSettings(
      status == PlaybackStatus.playing || status == PlaybackStatus.paused
          ? _ref.read(audioEngineProvider).position
          : _savedPosition,
    );
  }

  void positionChanged(Duration position) {
    if (!_ready || _state.status == PlaybackStatus.loading) return;
    if ((position - _savedPosition).abs() >= _step) _saveSettings(position);
  }

  void _saveSettings(Duration position) {
    _savedPosition = position;
    final s = _state;
    final repo = _ref.read(sessionRepositoryProvider);
    _write(() => repo.saveSettings(
          position: position,
          shuffle: s.shuffle,
          repeat: s.repeat,
          volume: s.volume,
        ));
  }

  /// Runs writes one after another so an older one never lands last.
  void _write(Future<void> Function() action) {
    _pending = _pending.then((_) => action()).catchError((Object _) {});
  }
}
