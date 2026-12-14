import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody/features/history/application/history_providers.dart';
import 'package:melody/features/player/application/player_controller.dart';
import 'package:melody/features/player/application/player_providers.dart';

import '../../support/fake_audio_engine.dart';
import '../../support/fake_history_repository.dart';

void main() {
  late FakeAudioEngine engine;
  late FakeHistoryRepository repo;
  late ProviderContainer container;

  final songs = [fakeSong(1), fakeSong(2)];

  PlayerController controller() =>
      container.read(playerControllerProvider.notifier);

  /// Emits one position per second from 0 to [seconds].
  Future<void> listenFor(int seconds) async {
    for (var s = 0; s <= seconds; s++) {
      engine.emitPosition(Duration(seconds: s));
      await pumpEventQueue();
    }
  }

  setUp(() {
    engine = FakeAudioEngine();
    repo = FakeHistoryRepository();
    container = ProviderContainer(
      overrides: [
        audioEngineProvider.overrideWithValue(engine),
        historyRepositoryProvider.overrideWithValue(repo),
      ],
    );
    container.listen(historyRecorderProvider, (_, _) {});
    container.read(playerControllerProvider);
  });

  tearDown(() async {
    container.dispose();
    await engine.close();
  });

  test('records a play after 30 seconds of listening', () async {
    await controller().playQueue(songs, 0);
    await listenFor(31);

    expect(repo.plays.length, 1);
    expect(repo.plays.single.songId, 1);
  });

  test('moving to the next track finishes the first play', () async {
    await controller().playQueue(songs, 0);
    await listenFor(35);
    await controller().next();
    await pumpEventQueue();

    expect(repo.plays.length, 1);
    expect(repo.plays.single.listenedMs, 35000);

    await listenFor(5);
    expect(repo.plays.length, 1); // 5s of the second song is not a play
  });
}