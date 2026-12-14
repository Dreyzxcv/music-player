import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody/features/favorites/application/favorites_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:melody/features/player/application/player_controller.dart';
import 'package:melody/features/player/application/player_providers.dart';
import 'package:melody/features/player/presentation/player_bar.dart';

import '../../support/fake_audio_engine.dart';
import '../../support/fake_favorites_repository.dart';

void main() {
  late FakeAudioEngine engine;

  setUp(() => engine = FakeAudioEngine());
  tearDown(() => engine.close());

  Future<ProviderContainer> pumpBar(
    WidgetTester tester, {
    bool compact = false,
  }) async {
    if (!compact) {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioEngineProvider.overrideWithValue(engine),
          favoritesRepositoryProvider.overrideWithValue(FakeFavoritesRepository()),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: PlayerBar(compact: compact),
            ),
          ),
        ),
      ),
    );
    return ProviderScope.containerOf(tester.element(find.byType(PlayerBar)));
  }

  final songs = [fakeSong(1), fakeSong(2)];

  testWidgets('idle state shows nothing playing and ignores play taps',
      (tester) async {
    await pumpBar(tester);

    expect(find.text('Nothing playing'), findsOneWidget);
    await tester.tap(find.byTooltip('Play'));
    await tester.pump();
    expect(engine.calls, isEmpty);
  });

  testWidgets('shows the current song and toggles play and pause',
      (tester) async {
    final container = await pumpBar(tester);

    await container.read(playerControllerProvider.notifier).playQueue(songs, 0);
    await tester.pump();

    expect(find.text('Song 1'), findsOneWidget);
    expect(find.text('Artist'), findsOneWidget);
    expect(find.text('3:00'), findsOneWidget);
    expect(find.byTooltip('Pause'), findsOneWidget);

    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();
    expect(engine.calls.last, 'pause');
    expect(find.byTooltip('Play'), findsOneWidget);
  });

  testWidgets('next button moves to the next song', (tester) async {
    final container = await pumpBar(tester);
    await container.read(playerControllerProvider.notifier).playQueue(songs, 0);
    await tester.pump();

    await tester.tap(find.byTooltip('Next'));
    await tester.pump();

    expect(find.text('Song 2'), findsOneWidget);
    expect(engine.loaded.last, '/music/2.mp3');
  });

  testWidgets('shows an error message when playback fails', (tester) async {
    engine.failPaths.addAll(['/music/1.mp3', '/music/2.mp3']);
    final container = await pumpBar(tester);

    await container.read(playerControllerProvider.notifier).playQueue(songs, 0);
    await tester.pump();

    expect(find.textContaining('Could not play'), findsOneWidget);
  });

  testWidgets('desktop bar has seek and volume sliders, compact has neither',
      (tester) async {
    await pumpBar(tester);
    expect(find.byType(Slider), findsNWidgets(2));

    await pumpBar(tester, compact: true);
    await tester.pump();
    expect(find.byType(Slider), findsNothing);
  });
}