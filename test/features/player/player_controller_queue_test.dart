import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody/features/player/application/player_controller.dart';
import 'package:melody/features/player/application/player_providers.dart';
import 'package:melody/features/player/domain/playback_state.dart';

import '../../support/fake_audio_engine.dart';

void main() {
  late FakeAudioEngine engine;
  late ProviderContainer container;

  PlayerController controller() =>
      container.read(playerControllerProvider.notifier);
  PlaybackState state() => container.read(playerControllerProvider);
  List<int> queueIds() => state().queue.map((s) => s.id).toList();

  final songs = [fakeSong(1), fakeSong(2), fakeSong(3), fakeSong(4)];

  setUp(() {
    engine = FakeAudioEngine();
    container = ProviderContainer(
      overrides: [
        audioEngineProvider.overrideWithValue(engine),
        randomProvider.overrideWithValue(Random(7)),
      ],
    );
    container.read(playerControllerProvider);
  });

  tearDown(() async {
    container.dispose();
    await engine.close();
  });

  group('playAt', () {
    test('jumps to the chosen track', () async {
      await controller().playQueue(songs, 0);
      await controller().playAt(2);

      expect(state().current?.id, 3);
      expect(engine.loaded.last, '/music/3.mp3');
    });

    test('ignores an out of range index', () async {
      await controller().playQueue(songs, 0);
      await controller().playAt(9);

      expect(state().currentIndex, 0);
      expect(engine.loaded.length, 1);
    });
  });

  group('removeFromQueue', () {
    test('removing before the current track keeps it playing', () async {
      await controller().playQueue(songs, 2);
      await controller().removeFromQueue(0);

      expect(queueIds(), [2, 3, 4]);
      expect(state().current?.id, 3);
      expect(state().currentIndex, 1);
      expect(engine.loaded.length, 1);
    });

    test('removing after the current track keeps it playing', () async {
      await controller().playQueue(songs, 1);
      await controller().removeFromQueue(3);

      expect(queueIds(), [1, 2, 3]);
      expect(state().current?.id, 2);
      expect(engine.loaded.length, 1);
    });

    test('removing the current track plays the one that follows', () async {
      await controller().playQueue(songs, 0);
      await controller().removeFromQueue(0);

      expect(queueIds(), [2, 3, 4]);
      expect(state().current?.id, 2);
      expect(engine.loaded.last, '/music/2.mp3');
      expect(state().status, PlaybackStatus.playing);
    });

    test('removing the current last track stops when repeat is off', () async {
      await controller().playQueue(songs, 3);
      await controller().removeFromQueue(3);

      expect(queueIds(), [1, 2, 3]);
      expect(state().currentIndex, isNull);
      expect(state().status, PlaybackStatus.idle);
      expect(engine.calls.last, 'pause');
    });

    test('removing the current last track wraps when repeat is all', () async {
      controller().cycleRepeat();
      await controller().playQueue(songs, 3);
      await controller().removeFromQueue(3);

      expect(state().current?.id, 1);
      expect(engine.loaded.last, '/music/1.mp3');
    });

    test('a removed song does not come back after unshuffling', () async {
      await controller().playQueue(songs, 0);
      controller().toggleShuffle();
      final removed = state().queue[1];

      await controller().removeFromQueue(1);
      controller().toggleShuffle();

      expect(queueIds().contains(removed.id), isFalse);
      expect(queueIds().length, 3);
    });

    test('ignores an out of range index', () async {
      await controller().playQueue(songs, 0);
      await controller().removeFromQueue(10);
      expect(queueIds(), [1, 2, 3, 4]);
    });
  });

  group('moveInQueue', () {
    test('keeps the current song playing without reloading', () async {
      await controller().playQueue(songs, 1);
      controller().moveInQueue(0, 3);

      expect(queueIds(), [2, 3, 4, 1]);
      expect(state().current?.id, 2);
      expect(state().currentIndex, 0);
      expect(engine.loaded.length, 1);
    });

    test('moving the current song follows it', () async {
      await controller().playQueue(songs, 0);
      controller().moveInQueue(0, 2);

      expect(queueIds(), [2, 3, 1, 4]);
      expect(state().current?.id, 1);
      expect(state().currentIndex, 2);
    });

    test('without shuffle the original order follows the move', () async {
      await controller().playQueue(songs, 0);
      controller().moveInQueue(0, 2);

      expect(state().originalQueue.map((s) => s.id).toList(), [2, 3, 1, 4]);
    });

    test('with shuffle the original order is untouched', () async {
      await controller().playQueue(songs, 0);
      controller().toggleShuffle();
      controller().moveInQueue(0, 2);
      controller().toggleShuffle();

      expect(queueIds(), [1, 2, 3, 4]);
    });

    test('ignores invalid moves', () async {
      await controller().playQueue(songs, 0);
      controller().moveInQueue(1, 1);
      controller().moveInQueue(0, 9);
      expect(queueIds(), [1, 2, 3, 4]);
    });
  });

  group('playNext and addToQueue', () {
    test('playNext inserts right after the current track', () async {
      await controller().playQueue(songs, 0);
      await controller().playNext(fakeSong(9));

      expect(queueIds(), [1, 9, 2, 3, 4]);
      expect(state().current?.id, 1);
      expect(engine.loaded.length, 1);
    });

    test('addToQueue appends to the end', () async {
      await controller().playQueue(songs, 0);
      await controller().addToQueue(fakeSong(9));

      expect(queueIds(), [1, 2, 3, 4, 9]);
      expect(engine.loaded.length, 1);
    });

    test('both start playback when the queue is empty', () async {
      await controller().playNext(fakeSong(9));
      expect(engine.loaded, ['/music/9.mp3']);
      expect(state().status, PlaybackStatus.playing);

      await controller().clearQueue();
      await controller().addToQueue(fakeSong(8));
      expect(engine.loaded.last, '/music/8.mp3');
    });

    test('playNext during shuffle is remembered when unshuffling', () async {
      final five = [...songs, fakeSong(5)];
      await controller().playQueue(five, 0);
      controller().toggleShuffle();
      await controller().playNext(fakeSong(9));

      expect(queueIds()[1], 9);

      controller().toggleShuffle();
      expect(queueIds(), [1, 9, 2, 3, 4, 5]);
    });
  });

  test('clearQueue stops playback and keeps the player settings', () async {
    controller().cycleRepeat();
    await controller().playQueue(songs, 1);
    await controller().clearQueue();

    expect(state().queue, isEmpty);
    expect(state().currentIndex, isNull);
    expect(state().status, PlaybackStatus.idle);
    expect(state().repeat, isNot(equals(PlaybackState().repeat)));
    expect(engine.calls.last, 'pause');
  });

  group('removeSongs', () {
    test('keeps playing when other songs are removed', () async {
      await controller().playQueue(songs, 2);
      await controller().removeSongs({1, 4});

      expect(queueIds(), [2, 3]);
      expect(state().current?.id, 3);
      expect(engine.loaded.length, 1);
    });

    test('stops when the current song is removed', () async {
      await controller().playQueue(songs, 0);
      await controller().removeSongs({1});

      expect(queueIds(), [2, 3, 4]);
      expect(state().current, isNull);
      expect(state().status, PlaybackStatus.idle);
      expect(engine.calls.last, 'pause');
    });
  });
}
