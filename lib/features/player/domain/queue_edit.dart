import '../../library/domain/library_song.dart';
import 'queue_logic.dart' show indexOfSong;

class QueueEdit {
  const QueueEdit(this.queue, this.currentIndex, {this.removedCurrent = false});

  final List<LibrarySong> queue;
  final int? currentIndex;

  /// True when the removed item was the playing track. [currentIndex] is then
  /// null and the caller decides what to play next.
  final bool removedCurrent;
}

/// Moves the item at [from] to final position [to] and keeps [current]
/// pointing at the same song.
QueueEdit moveItem(List<LibrarySong> queue, int? current, int from, int to) {
  final items = [...queue];
  items.insert(to, items.removeAt(from));

  var newCurrent = current;
  if (current != null) {
    if (from == current) {
      newCurrent = to;
    } else if (from < current && to >= current) {
      newCurrent = current - 1;
    } else if (from > current && to <= current) {
      newCurrent = current + 1;
    }
  }
  return QueueEdit(List.unmodifiable(items), newCurrent);
}

QueueEdit insertItem(
  List<LibrarySong> queue,
  int? current,
  int at,
  LibrarySong song,
) {
  final items = [...queue]..insert(at, song);
  final newCurrent = current != null && at <= current ? current + 1 : current;
  return QueueEdit(List.unmodifiable(items), newCurrent);
}

QueueEdit removeItem(List<LibrarySong> queue, int? current, int index) {
  final items = [...queue]..removeAt(index);
  final list = List<LibrarySong>.unmodifiable(items);
  if (current == null) return QueueEdit(list, null);
  if (index == current) return QueueEdit(list, null, removedCurrent: true);
  return QueueEdit(list, index < current ? current - 1 : current);
}

/// Removes the first entry with the same id as [song]. Used to keep the
/// unshuffled order in sync when a song is removed from the play order.
List<LibrarySong> removeFirstById(List<LibrarySong> list, LibrarySong song) {
  final i = list.indexWhere((s) => s.id == song.id);
  if (i < 0) return list;
  return List.unmodifiable([...list]..removeAt(i));
}

/// Inserts [song] right after [after] (or at the end when [after] is absent).
List<LibrarySong> insertAfterSong(
  List<LibrarySong> list,
  LibrarySong? after,
  LibrarySong song,
) {
  final i = indexOfSong(list, after);
  final at = i == null ? list.length : i + 1;
  return List.unmodifiable([...list]..insert(at, song));
}