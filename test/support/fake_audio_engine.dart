import 'dart:async';

import 'package:melody/features/library/domain/library_song.dart';
import 'package:melody/features/player/domain/audio_engine.dart';

class FakeAudioEngine implements AudioEngine {
  final _position = StreamController<Duration>.broadcast();
  final _duration = StreamController<Duration>.broadcast();
  final _playing = StreamController<bool>.broadcast();
  final _completed = StreamController<void>.broadcast();

  final loaded = <String>[];
  final calls = <String>[];
  final failPaths = <String>{};
  Duration currentPosition = Duration.zero;
  double volume = 1;

  void complete() => _completed.add(null);
  void emitPosition(Duration position) => _position.add(position);

  Future<void> close() async {
    await _position.close();
    await _duration.close();
    await _playing.close();
    await _completed.close();
  }

  @override
  Stream<Duration> get positionStream => _position.stream;
  @override
  Stream<Duration> get durationStream => _duration.stream;
  @override
  Stream<bool> get playingStream => _playing.stream;
  @override
  Stream<void> get completedStream => _completed.stream;
  @override
  Duration get position => currentPosition;

  @override
  Future<void> load(String filePath, {Duration start = Duration.zero}) async {
    loaded.add(filePath);
    currentPosition = start;
    if (failPaths.contains(filePath)) throw Exception('cannot load');
  }

  @override
  Future<void> play() async => calls.add('play');
  @override
  Future<void> pause() async => calls.add('pause');
  @override
  Future<void> seek(Duration position) async {
    calls.add('seek:${position.inMilliseconds}');
    currentPosition = position;
  }

  @override
  Future<void> setVolume(double v) async => volume = v;
  @override
  Future<void> dispose() async {}
}

LibrarySong fakeSong(int id, {bool missing = false}) => LibrarySong(
      id: id,
      title: 'Song $id',
      artist: 'Artist',
      durationMs: 180000,
      isMissing: missing,
      filePath: '/music/$id.mp3',
    );