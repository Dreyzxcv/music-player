import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody/features/library/domain/library_song.dart';
import 'package:melody/features/player/application/player_controller.dart';
import 'package:melody/features/player/application/player_providers.dart';
import 'package:melody/features/player/domain/playback_state.dart';

import '../../support/fake_audio_engine.dart';

LibrarySong song(int id, {bool missing = false}) => LibrarySong(
      id: id,
      title: 'Song $id',
      artist: 'Artist',
      durationMs: 180000,
      isMissing: missing,
      filePath: '/music/$id.mp3',
    );

void main() {
  late FakeAudioEngine engine;
  late ProviderContainer container;

  PlayerController controller() =>
      container.read(playerControllerProvider.notifier);
  PlaybackState state() => container.read(playerControllerProvider);

  final songs = [song(1), song(2), song(3)];

  setUp(() {
    engine = FakeAudioEngine();
    container = ProviderContainer(
      overrides: [
        audioEngineProvider.overrideWithValue(engine),
        randomProvider.overrideWithValue(Random(7)),
      ],
    );
    container.read(playerControllerProvider); // builds and subscribes
  });

  tearDown(() async {
    container.dispose();
    await engine.close();
  });

  test('playQueue loads the chosen track and plays it', () async {
    await controller().playQueue(songs, 1);

    expect(engine.loaded, ['/music/2.mp3']);
    expect(engine.calls, ['play']);
    expect(state().status, PlaybackStatus.playing);
    expect(state().currentIndex, 1);
    expect(state().current?.id, 2);
  });

  test('toggle pauses and resumes', () async {
    await controller().playQueue(songs, 0);

    await controller().togglePlayPause();
    expect(state().status, PlaybackStatus.paused);
    expect(engine.calls.last, 'pause');

    await controller().togglePlayPause();
    expect(state().status, PlaybackStatus.playing);
    expect(engine.calls.last, 'play');
  });

  test('next moves forward and stops at the end of the queue', () async {
    await controller().playQueue(songs, 1);

    await controller().next();
    expect(state().currentIndex, 2);

    await controller().next();
    expect(state().currentIndex, 2);
    expect(state().status, PlaybackStatus.paused);
    expect(engine.calls.sublist(engine.calls.length - 2), ['pause', 'seek:0']);
  });

  test('previous restarts the track after 3 seconds', () async {
    await controller().playQueue(songs, 1);
    engine.currentPosition = const Duration(seconds: 5);

    await controller().previous();

    expect(state().currentIndex, 1);
    expect(engine.calls.last, 'seek:0');
  });

  test('previous goes back early in the track', () async {
    await controller().playQueue(songs, 1);
    engine.currentPosition = const Duration(seconds: 1);

    await controller().previous();

    expect(state().currentIndex, 0);
    expect(engine.loaded.last, '/music/1.mp3');
  });

  test('finishing a track advances automatically', () async {
    await controller().playQueue(songs, 0);

    engine.complete();
    await pumpEventQueue();

    expect(state().currentIndex, 1);
    expect(engine.loaded, ['/music/1.mp3', '/music/2.mp3']);
  });

  test('repeat one replays the same track when it finishes', () async {
    controller()
      ..cycleRepeat()
      ..cycleRepeat();
    await controller().playQueue(songs, 0);

    engine.complete();
    await pumpEventQueue();

    expect(state().currentIndex, 0);
    expect(engine.loaded, ['/music/1.mp3', '/music/1.mp3']);
  });

  test('finishing the last track pauses when repeat is off', () async {
    await controller().playQueue(songs, 2);

    engine.complete();
    await pumpEventQueue();

    expect(state().status, PlaybackStatus.paused);
    expect(engine.loaded, ['/music/3.mp3']);
  });

  test('a track that fails to load is skipped', () async {
    engine.failPaths.add('/music/1.mp3');

    await controller().playQueue(songs, 0);

    expect(engine.loaded, ['/music/1.mp3', '/music/2.mp3']);
    expect(state().currentIndex, 1);
    expect(state().status, PlaybackStatus.playing);
  });

  test('when every track fails it stops with an error, not a loop', () async {
    engine.failPaths.addAll(['/music/1.mp3', '/music/2.mp3', '/music/3.mp3']);
    controller().cycleRepeat(); // repeat all would loop forever without a guard

    await controller().playQueue(songs, 0);

    expect(engine.loaded.length, 3);
    expect(state().status, PlaybackStatus.error);
    expect(state().errorMessage, isNotNull);
  });

  test('shuffle keeps the current song and unshuffle restores the order',
      () async {
    final five = [song(1), song(2), song(3), song(4), song(5)];
    await controller().playQueue(five, 2);

    controller().toggleShuffle();
    expect(state().shuffle, isTrue);
    expect(state().currentIndex, 0);
    expect(state().current?.id, 3);

    controller().toggleShuffle();
    expect(state().shuffle, isFalse);
    expect(state().queue.map((s) => s.id).toList(), [1, 2, 3, 4, 5]);
    expect(state().currentIndex, 2);
  });

  test('setVolume clamps to 0..1', () async {
    await controller().setVolume(1.7);
    expect(state().volume, 1.0);
    expect(engine.volume, 1.0);

    await controller().setVolume(-1);
    expect(state().volume, 0.0);
  });
}