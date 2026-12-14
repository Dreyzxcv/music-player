import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:melody/features/library/application/library_providers.dart';
import 'package:melody/features/library/domain/library_song.dart';
import 'package:melody/features/library/presentation/library_screen.dart';
import 'package:melody/features/player/application/player_providers.dart';

import '../../support/fake_audio_engine.dart';

void main() {
  testWidgets('lists songs from the repository', (tester) async {
    final engine = FakeAudioEngine();
    addTearDown(engine.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioEngineProvider.overrideWithValue(engine),
          songsProvider.overrideWith(
            (ref) => Stream.value(const [
              LibrarySong(
                id: 1,
                title: 'Alpha',
                artist: 'Artist',
                durationMs: 65000,
                isMissing: false,
              ),
              LibrarySong(
                id: 2,
                title: 'Beta',
                artist: 'Artist',
                durationMs: 1000,
                isMissing: true,
              ),
            ]),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: LibraryScreen())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('1:05'), findsOneWidget);
    expect(find.text('Artist · file missing'), findsOneWidget);
  });

  testWidgets('tapping a song plays it with the list as the queue',
      (tester) async {
    final engine = FakeAudioEngine();
    addTearDown(engine.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioEngineProvider.overrideWithValue(engine),
          songsProvider.overrideWith(
            (ref) => Stream.value([fakeSong(1), fakeSong(2), fakeSong(3)]),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: LibraryScreen())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Song 2'));
    await tester.pumpAndSettle();

    expect(engine.loaded, ['/music/2.mp3']);
    expect(engine.calls, ['play']);
  });
}