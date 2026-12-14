import 'package:flutter_test/flutter_test.dart';
import 'package:melody/features/history/domain/play_tracker.dart';

Duration s(int seconds) => Duration(seconds: seconds);

void tick(PlayTracker t, int second, {bool playing = true}) =>
    t.onPosition(s(second), playing: playing);

void main() {
  test('threshold is 30s, or half of tracks shorter than a minute', () {
    expect(playThreshold(const Duration(minutes: 3)), s(30));
    expect(playThreshold(s(60)), s(30));
    expect(playThreshold(s(40)), s(20));
    expect(playThreshold(s(10)), s(5));
    expect(playThreshold(Duration.zero), s(30));
  });

  test('counts continuous playback', () {
    final t = PlayTracker();
    for (var i = 0; i <= 10; i++) {
      tick(t, i);
    }

    expect(t.listened, s(10));
    expect(t.isCounted(s(20)), isTrue); // threshold 10s
    expect(t.isCounted(const Duration(minutes: 3)), isFalse); // threshold 30s
  });

  test('the first position only sets the starting point', () {
    final t = PlayTracker();
    tick(t, 120);
    expect(t.listened, Duration.zero);
  });

  test('forward and backward seeks are not listening time', () {
    final t = PlayTracker();
    for (var i = 0; i <= 5; i++) {
      tick(t, i);
    }
    tick(t, 100); // seek forward
    tick(t, 101);
    tick(t, 50); // seek backward
    tick(t, 51);

    expect(t.listened, s(7));
  });

  test('paused time does not count', () {
    final t = PlayTracker();
    for (var i = 0; i <= 40; i++) {
      tick(t, i, playing: false);
    }
    expect(t.listened, Duration.zero);
  });

  test('reachedEnd is true within two seconds of the end', () {
    final t = PlayTracker();
    tick(t, 38);
    expect(t.reachedEnd(s(40)), isTrue);
    tick(t, 30);
    expect(t.reachedEnd(s(40)), isFalse);
    expect(t.reachedEnd(Duration.zero), isFalse);
  });
}