import '../../library/domain/library_song.dart';
import 'repeat_mode.dart';

enum PlaybackStatus { idle, loading, playing, paused, error }

class PlaybackState {
  const PlaybackState({
    this.queue = const [],
    this.originalQueue = const [],
    this.currentIndex,
    this.status = PlaybackStatus.idle,
    this.duration = Duration.zero,
    this.repeat = RepeatMode.off,
    this.shuffle = false,
    this.volume = 1.0,
    this.errorMessage,
  });

  /// Current play order (shuffled when [shuffle] is true).
  final List<LibrarySong> queue;

  /// Unshuffled order, used to restore the queue when shuffle is turned off.
  final List<LibrarySong> originalQueue;

  final int? currentIndex;
  final PlaybackStatus status;
  final Duration duration;
  final RepeatMode repeat;
  final bool shuffle;
  final double volume;
  final String? errorMessage;

  LibrarySong? get current {
    final i = currentIndex;
    if (i == null || i < 0 || i >= queue.length) return null;
    return queue[i];
  }

  bool get isPlaying => status == PlaybackStatus.playing;

  PlaybackState copyWith({
    List<LibrarySong>? queue,
    List<LibrarySong>? originalQueue,
    int? currentIndex,
    PlaybackStatus? status,
    Duration? duration,
    RepeatMode? repeat,
    bool? shuffle,
    double? volume,
    String? errorMessage,
    bool clearError = false,
    bool clearCurrentIndex = false,
  }) {
    return PlaybackState(
      queue: queue ?? this.queue,
      originalQueue: originalQueue ?? this.originalQueue,
      currentIndex: clearCurrentIndex ? null : (currentIndex ?? this.currentIndex),
      status: status ?? this.status,
      duration: duration ?? this.duration,
      repeat: repeat ?? this.repeat,
      shuffle: shuffle ?? this.shuffle,
      volume: volume ?? this.volume,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}