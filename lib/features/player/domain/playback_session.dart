import '../../library/domain/library_song.dart';
import 'repeat_mode.dart';

/// Everything needed to resume where the user left off.
class PlaybackSession {
  const PlaybackSession({
    this.queue = const [],
    this.originalQueue = const [],
    this.currentIndex,
    this.position = Duration.zero,
    this.shuffle = false,
    this.repeat = RepeatMode.off,
    this.volume = 1.0,
  });

  final List<LibrarySong> queue;
  final List<LibrarySong> originalQueue;
  final int? currentIndex;
  final Duration position;
  final bool shuffle;
  final RepeatMode repeat;
  final double volume;
}
