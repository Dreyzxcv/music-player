import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database/database_provider.dart';
import '../../library/domain/library_song.dart';
import '../../player/application/player_controller.dart';
import '../../player/application/player_providers.dart';
import '../data/drift_history_repository.dart';
import '../domain/history_repository.dart';
import 'history_recorder.dart';

final historyRepositoryProvider = Provider<HistoryRepository>(
  (ref) => DriftHistoryRepository(ref.watch(databaseProvider)),
);

final songStatsProvider = StreamProvider<List<SongPlayStats>>(
  (ref) => ref.watch(historyRepositoryProvider).watchSongStats(),
);

/// Must be listened to (not just read) at startup, see main.dart.
/// Riverpod 3 pauses the subscriptions of providers nobody listens to.
final historyRecorderProvider = Provider<HistoryRecorder>((ref) {
  final recorder = HistoryRecorder(ref.watch(historyRepositoryProvider));

  ref.listen<LibrarySong?>(
    playerControllerProvider.select((s) => s.current),
    (_, song) => recorder.trackChanged(
      song,
      ref.read(playerControllerProvider).duration,
    ),
  );
  ref.listen<Duration>(
    playerControllerProvider.select((s) => s.duration),
    (_, length) => recorder.lengthChanged(length),
  );
  ref.listen<AsyncValue<Duration>>(positionProvider, (_, next) {
    final position = next.value;
    if (position == null) return;
    recorder.onPosition(
      position,
      playing: ref.read(playerControllerProvider).isPlaying,
    );
  });

  ref.onDispose(recorder.dispose);
  return recorder;
});