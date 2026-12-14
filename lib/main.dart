import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio_media_kit/just_audio_media_kit.dart';
import 'package:material_ui/material_ui.dart';

import 'app/melody_app.dart';
import 'features/history/application/history_providers.dart';
import 'features/player/application/session_providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Must run before the first AudioPlayer is created. Only the Windows
  // backend is enabled because media_kit_libs_windows_audio is the only
  // native lib in pubspec. Android uses just_audio's built-in player.
  JustAudioMediaKit.ensureInitialized(linux: false, windows: true);

  final container = ProviderContainer();
  // Background services that must run for the whole app lifetime.
  container.listen(historyRecorderProvider, (_, _) {});
  container.listen(sessionKeeperProvider, (_, _) {});

  runApp(
    UncontrolledProviderScope(container: container, child: const MelodyApp()),
  );
}