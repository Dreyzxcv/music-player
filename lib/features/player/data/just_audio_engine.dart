import 'dart:async';

import 'package:just_audio/just_audio.dart';

import '../domain/audio_engine.dart';

class JustAudioEngine implements AudioEngine {
  JustAudioEngine({AudioPlayer? player}) : _player = player ?? AudioPlayer();

  final AudioPlayer _player;

  @override
  Stream<Duration> get positionStream => _player.positionStream;

  @override
  Stream<Duration> get durationStream =>
      _player.durationStream.map((d) => d ?? Duration.zero);

  @override
  Stream<bool> get playingStream => _player.playingStream;

  @override
  Stream<void> get completedStream => _player.processingStateStream
      .distinct()
      .where((s) => s == ProcessingState.completed)
      .map<void>((_) {});

  @override
  Duration get position => _player.position;

  @override
  Future<void> load(String filePath, {Duration start = Duration.zero}) async {
    await _player.setFilePath(filePath, initialPosition: start);
  }

  // just_audio's play() only completes when playback is paused or finished,
  // so it must not be awaited.
  @override
  Future<void> play() async {
    unawaited(_player.play().catchError((Object _) {}));
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  @override
  Future<void> dispose() => _player.dispose();
}