import 'package:flutter_test/flutter_test.dart';
import 'package:melody/features/player/domain/queue_edit.dart';

import '../../support/fake_audio_engine.dart';

List<int> ids(List list) => list.map<int>((s) => s.id as int).toList();

void main() {
  final q = [fakeSong(1), fakeSong(2), fakeSong(3), fakeSong(4)];

  group('moveItem', () {
    test('moving an earlier item past the current one shifts current back', () {
      final r = moveItem(q, 2, 0, 3);
      expect(ids(r.queue), [2, 3, 4, 1]);
      expect(r.currentIndex, 1);
    });

    test('moving a later item before the current one shifts current forward',
        () {
      final r = moveItem(q, 2, 3, 0);
      expect(ids(r.queue), [4, 1, 2, 3]);
      expect(r.currentIndex, 3);
    });

    test('moving the current item follows it', () {
      final r = moveItem(q, 1, 1, 3);
      expect(ids(r.queue), [1, 3, 4, 2]);
      expect(r.currentIndex, 3);
    });

    test('moves that do not cross the current item leave it unchanged', () {
      final r = moveItem(q, 2, 0, 1);
      expect(ids(r.queue), [2, 1, 3, 4]);
      expect(r.currentIndex, 2);
    });

    test('moving onto the current position from before shifts it back', () {
      final r = moveItem(q, 2, 1, 2);
      expect(ids(r.queue), [1, 3, 2, 4]);
      expect(r.currentIndex, 1);
    });

    test('works without a current item', () {
      final r = moveItem(q, null, 0, 2);
      expect(ids(r.queue), [2, 3, 1, 4]);
      expect(r.currentIndex, isNull);
    });
  });

  group('insertItem', () {
    test('inserting after the current item keeps its index', () {
      final r = insertItem(q, 1, 2, fakeSong(9));
      expect(ids(r.queue), [1, 2, 9, 3, 4]);
      expect(r.currentIndex, 1);
    });

    test('inserting at or before the current item shifts it', () {
      final r = insertItem(q, 1, 0, fakeSong(9));
      expect(ids(r.queue), [9, 1, 2, 3, 4]);
      expect(r.currentIndex, 2);
    });
  });

  group('removeItem', () {
    test('removing before the current item shifts it back', () {
      final r = removeItem(q, 2, 0);
      expect(ids(r.queue), [2, 3, 4]);
      expect(r.currentIndex, 1);
      expect(r.removedCurrent, isFalse);
    });

    test('removing after the current item keeps it', () {
      final r = removeItem(q, 1, 3);
      expect(ids(r.queue), [1, 2, 3]);
      expect(r.currentIndex, 1);
    });

    test('removing the current item reports it', () {
      final r = removeItem(q, 1, 1);
      expect(ids(r.queue), [1, 3, 4]);
      expect(r.currentIndex, isNull);
      expect(r.removedCurrent, isTrue);
    });
  });

  test('removeFirstById removes only the first match', () {
    final withDup = [fakeSong(1), fakeSong(2), fakeSong(1)];
    expect(ids(removeFirstById(withDup, fakeSong(1))), [2, 1]);
    expect(ids(removeFirstById(withDup, fakeSong(9))), [1, 2, 1]);
  });

  test('insertAfterSong places the song after a known song or at the end', () {
    expect(ids(insertAfterSong(q, fakeSong(2), fakeSong(9))), [1, 2, 9, 3, 4]);
    expect(ids(insertAfterSong(q, fakeSong(7), fakeSong(9))), [1, 2, 3, 4, 9]);
    expect(ids(insertAfterSong(q, null, fakeSong(9))), [1, 2, 3, 4, 9]);
  });
}