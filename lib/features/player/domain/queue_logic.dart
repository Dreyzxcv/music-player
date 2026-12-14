import 'dart:math';

import '../../library/domain/library_song.dart';
import 'repeat_mode.dart';

bool _playable(LibrarySong song) => !song.isMissing && song.filePath != null;

/// Index of the next playable track, or null when the queue has ended.
///
/// [auto] is true when the track finished by itself. In that case
/// [RepeatMode.one] replays the same track. A manual "next" always moves on.
int? nextIndex(
  List<LibrarySong> queue,
  int? current,
  RepeatMode repeat, {
  bool auto = false,
}) {
  if (current == null || queue.isEmpty) return null;
  if (auto && repeat == RepeatMode.one && _playable(queue[current])) {
    return current;
  }
  for (var step = 1; step <= queue.length; step++) {
    var i = current + step;
    if (i >= queue.length) {
      if (repeat == RepeatMode.off) return null;
      i %= queue.length;
    }
    if (_playable(queue[i])) return i;
  }
  return null;
}

/// Index of the previous playable track, or null when there is none.
int? previousIndex(List<LibrarySong> queue, int? current, RepeatMode repeat) {
  if (current == null || queue.isEmpty) return null;
  for (var step = 1; step <= queue.length; step++) {
    var i = current - step;
    if (i < 0) {
      if (repeat == RepeatMode.off) return null;
      i += queue.length;
    }
    if (_playable(queue[i])) return i;
  }
  return null;
}

class ShuffleResult {
  const ShuffleResult(this.queue, this.currentIndex);

  final List<LibrarySong> queue;
  final int? currentIndex;
}

/// Shuffles the queue, keeping the current track first so playback is not
/// interrupted.
ShuffleResult shuffleQueue(
  List<LibrarySong> queue,
  int? currentIndex,
  Random random,
) {
  if (queue.isEmpty) return const ShuffleResult([], null);
  final rest = [...queue];
  final head = currentIndex == null ? null : rest.removeAt(currentIndex);
  rest.shuffle(random);
  return ShuffleResult(
    List.unmodifiable([?head, ...rest]),
    head == null ? null : 0,
  );
}

/// Position of [song] inside [queue], matched by id.
int? indexOfSong(List<LibrarySong> queue, LibrarySong? song) {
  if (song == null) return null;
  final i = queue.indexWhere((s) => s.id == song.id);
  return i < 0 ? null : i;
}