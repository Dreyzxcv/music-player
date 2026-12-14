/// Abstraction over the platform audio backend. The controller only talks to
/// this interface, so the backend can be swapped (or faked in tests) without
/// touching playback logic.
abstract interface class AudioEngine {
  Stream<Duration> get positionStream;
  Stream<Duration> get durationStream;
  Stream<bool> get playingStream;

  /// Emits once each time the loaded track plays to its end.
  Stream<void> get completedStream;

  Duration get position;

  Future<void> load(String filePath, {Duration start = Duration.zero});

  /// Starts playback and returns immediately (does not wait for the track
  /// to finish).
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);
  Future<void> setVolume(double volume);
  Future<void> dispose();
}