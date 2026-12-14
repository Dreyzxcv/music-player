import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/just_audio_engine.dart';
import '../domain/audio_engine.dart';

final audioEngineProvider = Provider<AudioEngine>((ref) {
  final engine = JustAudioEngine();
  ref.onDispose(engine.dispose);
  return engine;
});

/// Injectable so tests can use a seeded Random.
final randomProvider = Provider<Random>((ref) => Random());

/// Position changes many times per second, so it lives outside
/// PlaybackState and only the progress bar watches it.
final positionProvider = StreamProvider<Duration>(
  (ref) => ref.watch(audioEngineProvider).positionStream,
);