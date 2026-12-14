import 'package:flutter_test/flutter_test.dart';
import 'package:melody/features/history/application/history_recorder.dart';

import '../../support/fake_audio_engine.dart';
import '../../support/fake_history_repository.dart';

/// Simulates listening from [from] to [to] seconds, one position tick per second.
void listen(HistoryRecorder r, int from, int to, {bool playing = true}) {
  for (var s = from; s <= to; s++) {
    r.onPosition(Duration(seconds: s), playing: playing);
  }
}

void main() {
  late FakeHistoryRepository repo;
  late HistoryRecorder recorder;
  final startedAt = DateTime(2026, 12, 14, 9);
  const long = Duration(seconds: 200);

  setUp(() {
    repo = FakeHistoryRepository();
    recorder = HistoryRecorder(repo, clock: () => startedAt);
  });

  test('a track skipped before the threshold is not recorded', () async {
    recorder.trackChanged(fakeSong(1), long);
    listen(recorder, 0, 10);
    recorder.trackChanged(null, Duration.zero);
    await pumpEventQueue();

    expect(repo.plays, isEmpty);
  });

  test('records once at 30s and updates the entry when the track changes',
      () async {
    recorder.trackChanged(fakeSong(1), long);
    listen(recorder, 0, 35);

    expect(repo.plays.length, 1);
    expect(repo.plays.single.songId, 1);
    expect(repo.plays.single.playedAt, startedAt);
    expect(repo.plays.single.listenedMs, 30000);

    recorder.trackChanged(null, Duration.zero);
    await pumpEventQueue();

    expect(repo.plays.length, 1);
    expect(repo.plays.single.listenedMs, 35000);
    expect(repo.plays.single.completed, isFalse);
  });

  test('a short track counts at half its length', () {
    recorder.trackChanged(fakeSong(1), const Duration(seconds: 40));
    listen(recorder, 0, 20);

    expect(repo.plays.length, 1);
  });

  test('a track that plays to the end is marked completed', () async {
    recorder.trackChanged(fakeSong(1), const Duration(seconds: 40));
    listen(recorder, 0, 40);
    recorder.trackChanged(fakeSong(2), long);
    await pumpEventQueue();

    expect(repo.plays.single.completed, isTrue);
    expect(repo.plays.single.listenedMs, 40000);
  });

  test('seeking forward does not add listening time', () {
    recorder.trackChanged(fakeSong(1), long);
    listen(recorder, 0, 10);
    listen(recorder, 150, 160);

    expect(repo.plays, isEmpty); // 20s listened, not 30s
  });

  test('paused time does not count', () {
    recorder.trackChanged(fakeSong(1), long);
    listen(recorder, 0, 40, playing: false);

    expect(repo.plays, isEmpty);
  });

  test('repeat one records a second play of the same song', () async {
    recorder.trackChanged(fakeSong(1), const Duration(seconds: 40));
    listen(recorder, 0, 40);
    expect(repo.plays.length, 1);

    // The track restarts from the beginning.
    listen(recorder, 0, 40);
    await pumpEventQueue();

    expect(repo.plays.length, 2);
    expect(repo.plays.first.completed, isTrue);
    expect(repo.plays.last.songId, 1);
  });

  test('a later length update moves the threshold', () {
    recorder.trackChanged(fakeSong(1), Duration.zero); // unknown: 30s rule
    recorder.lengthChanged(const Duration(seconds: 40)); // now 20s
    listen(recorder, 0, 20);

    expect(repo.plays.length, 1);
  });

  test('a failing database never throws', () async {
    repo.failRecord = true;
    recorder.trackChanged(fakeSong(1), long);

    listen(recorder, 0, 35);
    recorder.trackChanged(null, Duration.zero);
    await pumpEventQueue();

    expect(repo.plays, isEmpty);
  });
}