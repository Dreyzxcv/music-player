const _fullThreshold = Duration(seconds: 30);

/// How long a track must be listened to before it counts as played:
/// 30 seconds, or half of the track when it is shorter than a minute.
/// An unknown length (zero) uses the 30 second rule.
Duration playThreshold(Duration trackLength) {
  if (trackLength <= Duration.zero) return _fullThreshold;
  final half = trackLength ~/ 2;
  return half < _fullThreshold ? half : _fullThreshold;
}

/// Accumulates real listening time from position updates.
///
/// Only small forward steps while playing count. Seeks (forward or backward)
/// and paused time add nothing.
class PlayTracker {
  PlayTracker({
    this.maxStep = const Duration(seconds: 2),
    this.endTolerance = const Duration(seconds: 2),
  });

  /// Position jumps larger than this are treated as seeks.
  final Duration maxStep;

  /// How close to the end the last position must be to count as finished.
  final Duration endTolerance;

  Duration _listened = Duration.zero;
  Duration? _last;

  Duration get listened => _listened;
  Duration? get lastPosition => _last;

  void onPosition(Duration position, {required bool playing}) {
    final last = _last;
    _last = position;
    if (!playing || last == null) return;
    final step = position - last;
    if (step > Duration.zero && step <= maxStep) _listened += step;
  }

  bool isCounted(Duration trackLength) =>
      _listened >= playThreshold(trackLength);

  bool reachedEnd(Duration trackLength) {
    final last = _last;
    return last != null &&
        trackLength > Duration.zero &&
        last >= trackLength - endTolerance;
  }
}