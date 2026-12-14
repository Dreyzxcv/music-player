import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:melody/features/library/domain/library_song.dart';
import 'package:melody/features/player/domain/queue_logic.dart';
import 'package:melody/features/player/domain/repeat_mode.dart';

LibrarySong song(int id, {bool missing = false}) => LibrarySong(
      id: id,
      title: 'Song $id',
      artist: 'Artist',
      durationMs: 180000,
      isMissing: missing,
      filePath: '/music/$id.mp3',
    );

void main() {
  final q = [song(1), song(2), song(3)];

  group('nextIndex', () {
    test('advances by one', () {
      expect(nextIndex(q, 0, RepeatMode.off), 1);
    });

    test('returns null at the end when repeat is off', () {
      expect(nextIndex(q, 2, RepeatMode.off), isNull);
    });

    test('wraps to the start when repeat is all', () {
      expect(nextIndex(q, 2, RepeatMode.all), 0);
    });

    test('repeat one replays on auto advance but not on manual next', () {
      expect(nextIndex(q, 1, RepeatMode.one, auto: true), 1);
      expect(nextIndex(q, 1, RepeatMode.one), 2);
    });

    test('skips missing songs', () {
      final withMissing = [song(1), song(2, missing: true), song(3)];
      expect(nextIndex(withMissing, 0, RepeatMode.off), 2);
    });

    test('returns null when nothing is playable', () {
      final allMissing = [song(1, missing: true), song(2, missing: true)];
      expect(nextIndex(allMissing, 0, RepeatMode.all), isNull);
    });

    test('returns null for an empty queue or no current track', () {
      expect(nextIndex(const [], 0, RepeatMode.off), isNull);
      expect(nextIndex(q, null, RepeatMode.off), isNull);
    });
  });

  group('previousIndex', () {
    test('goes back by one', () {
      expect(previousIndex(q, 1, RepeatMode.off), 0);
    });

    test('returns null at the start when repeat is off', () {
      expect(previousIndex(q, 0, RepeatMode.off), isNull);
    });

    test('wraps to the end when repeat is all', () {
      expect(previousIndex(q, 0, RepeatMode.all), 2);
    });

    test('skips missing songs', () {
      final withMissing = [song(1), song(2, missing: true), song(3)];
      expect(previousIndex(withMissing, 2, RepeatMode.off), 0);
    });
  });

  group('shuffleQueue', () {
    final five = [song(1), song(2), song(3), song(4), song(5)];

    test('keeps the current song first and all songs present', () {
      final result = shuffleQueue(five, 2, Random(3));
      expect(result.queue.first.id, 3);
      expect(result.currentIndex, 0);
      expect(result.queue.map((s) => s.id).toList()..sort(), [1, 2, 3, 4, 5]);
    });

    test('works without a current song', () {
      final result = shuffleQueue(five, null, Random(3));
      expect(result.currentIndex, isNull);
      expect(result.queue.map((s) => s.id).toList()..sort(), [1, 2, 3, 4, 5]);
    });

    test('handles an empty queue', () {
      final result = shuffleQueue(const [], null, Random(1));
      expect(result.queue, isEmpty);
      expect(result.currentIndex, isNull);
    });
  });

  group('indexOfSong', () {
    test('finds a song by id', () {
      expect(indexOfSong(q, song(3)), 2);
    });

    test('returns null when absent or no song given', () {
      expect(indexOfSong(q, song(9)), isNull);
      expect(indexOfSong(q, null), isNull);
    });
  });
}