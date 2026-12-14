import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody/features/favorites/application/favorites_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:melody/features/library/application/library_providers.dart';
import 'package:melody/features/library/domain/library_song.dart';
import 'package:melody/features/library/presentation/library_screen.dart';
import 'package:melody/features/player/application/player_providers.dart';
import 'package:melody/features/player/application/player_controller.dart';

import '../../support/fake_audio_engine.dart';
import '../../support/fake_favorites_repository.dart';

void main() {
  testWidgets('lists songs from the repository', (tester) async {
    final engine = FakeAudioEngine();
    addTearDown(engine.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioEngineProvider.overrideWithValue(engine),
          favoritesRepositoryProvider.overrideWithValue(FakeFavoritesRepository()),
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
          favoritesRepositoryProvider.overrideWithValue(FakeFavoritesRepository()),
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

    testWidgets('row menu adds songs to the queue', (tester) async {
    final engine = FakeAudioEngine();
    addTearDown(engine.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioEngineProvider.overrideWithValue(engine),
          favoritesRepositoryProvider.overrideWithValue(FakeFavoritesRepository()),
          songsProvider.overrideWith(
            (ref) => Stream.value([fakeSong(1), fakeSong(2)]),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: LibraryScreen())),
      ),
    );
    await tester.pumpAndSettle();
    final container =
        ProviderScope.containerOf(tester.element(find.byType(LibraryScreen)));

    // Empty queue: "Add to queue" starts playback.
    await tester.tap(find.byTooltip('More').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to queue'));
    await tester.pumpAndSettle();
    expect(engine.loaded, ['/music/1.mp3']);

    // Playing: "Play next" inserts after the current song without reloading.
    await tester.tap(find.byTooltip('More').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play next'));
    await tester.pumpAndSettle();

    final queue = container.read(playerControllerProvider).queue;
    expect(queue.map((s) => s.id).toList(), [1, 2]);
    expect(engine.loaded.length, 1);
  });

  testWidgets('heart likes a song and the liked filter shows only it',
      (tester) async {
    final engine = FakeAudioEngine();
    final favorites = FakeFavoritesRepository();
    addTearDown(engine.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioEngineProvider.overrideWithValue(engine),
          favoritesRepositoryProvider.overrideWithValue(favorites),
          songsProvider.overrideWith(
            (ref) => Stream.value([fakeSong(1), fakeSong(2)]),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: LibraryScreen())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Like').last);
    await tester.pumpAndSettle();
    expect(favorites.ids, {2});

    await tester.tap(find.text('Liked songs'));
    await tester.pumpAndSettle();
    expect(find.text('Song 2'), findsOneWidget);
    expect(find.text('Song 1'), findsNothing);

    await tester.tap(find.byTooltip('Unlike'));
    await tester.pumpAndSettle();
    expect(find.text('No liked songs yet'), findsOneWidget);
  });
}
