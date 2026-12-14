import '../../library/domain/library_song.dart';
import 'playback_session.dart';
import 'repeat_mode.dart';

abstract class SessionRepository {
  Future<PlaybackSession> load();

  Future<void> saveQueue({
    required List<LibrarySong> queue,
    required List<LibrarySong> originalQueue,
    required int? currentIndex,
  });

  Future<void> saveSettings({
    required Duration position,
    required bool shuffle,
    required RepeatMode repeat,
    required double volume,
  });
}
