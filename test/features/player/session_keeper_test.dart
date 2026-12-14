import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody/features/library/domain/library_song.dart';
import 'package:melody/features/player/application/player_controller.dart';
import 'package:melody/features/player/application/player_providers.dart';
import 'package:melody/features/player/application/session_providers.dart';
import 'package:melody/features/player/domain/playback_session.dart';
import 'package:melody/features/player/domain/playback_state.dart';
import 'package:melody/features/player/domain/repeat_mode.dart';
import 'package:melody/features/player/domain/session_repository.dart';

import '../../support/fake_audio_engine.dart';

class _FakeSessionRepository implements SessionRepository {
  PlaybackSession saved = const PlaybackSession();
  List<LibrarySong> queue = [];
  Duration position = Duration.zero;

  @override
  Future<PlaybackSession> load() async => saved;

  @override
  Future<void> saveQueue({
    required List<LibrarySong> queue,
    required List<LibrarySong> originalQueue,
    required int? currentIndex,
  }) async =>
      this.queue = queue;

  @override
  Future<void> saveSettings({
    required Duration position,
    required bool shuffle,
    required RepeatMode repeat,
    required double volume,
  }) async =>
      this.position = position;
}

void main() {
  late FakeAudioEngine engine;
  late _FakeSessionRepository repo;
  late ProviderContainer container;
  final songs = [fakeSong(1), fakeSong(2)];

  setUp(() {
    engine = FakeAudioEngine();
    repo = _FakeSessionRepository();
    container = ProviderContainer(
      overrides: [
        audioEngineProvider.overrideWithValue(engine),
        sessionRepositoryProvider.overrideWithValue(repo),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await engine.close();
  });

  Future<void> start() async {
    container.listen(sessionKeeperProvider, (_, _) {});
    await container.read(sessionKeeperProvider).restored;
    await pumpEventQueue();
  }

  test('restores the saved track, paused at its position', () async {
    repo.saved = PlaybackSession(
      queue: songs,
      originalQueue: songs,
      currentIndex: 1,
      position: const Duration(seconds: 42),
    );

    await start();

    final state = container.read(playerControllerProvider);
    expect(state.current?.id, 2);
    expect(state.status, PlaybackStatus.paused);
    expect(engine.position, const Duration(seconds: 42));
    expect(engine.calls, isNot(contains('play')));
    expect(repo.position, const Duration(seconds: 42));
  });

  test('saves the queue and the position while playing', () async {
    await start();
    await container.read(playerControllerProvider.notifier).playQueue(songs, 0);
    await pumpEventQueue();
    expect(repo.queue.length, 2);

    engine.emitPosition(const Duration(seconds: 3));
    await pumpEventQueue();
    expect(repo.position, Duration.zero);

    engine.emitPosition(const Duration(seconds: 6));
    await pumpEventQueue();
    expect(repo.position, const Duration(seconds: 6));
  });
}
