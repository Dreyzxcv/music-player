import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:melody/features/player/application/player_controller.dart';
import 'package:melody/features/player/application/player_providers.dart';
import 'package:melody/features/player/presentation/queue_panel.dart';

import '../../support/fake_audio_engine.dart';

void main() {
  late FakeAudioEngine engine;

  setUp(() => engine = FakeAudioEngine());
  tearDown(() => engine.close());

  Future<ProviderContainer> pumpPanel(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [audioEngineProvider.overrideWithValue(engine)],
        child: const MaterialApp(home: Scaffold(body: QueuePanel())),
      ),
    );
    return ProviderScope.containerOf(tester.element(find.byType(QueuePanel)));
  }

  final songs = [fakeSong(1), fakeSong(2), fakeSong(3)];

  testWidgets('shows an empty state when nothing is queued', (tester) async {
    await pumpPanel(tester);

    expect(find.text('Queue is empty'), findsOneWidget);
    expect(find.text('Clear'), findsNothing);
  });

  testWidgets('lists queued songs and plays the tapped one', (tester) async {
    final container = await pumpPanel(tester);
    await container.read(playerControllerProvider.notifier).playQueue(songs, 0);
    await tester.pump();

    expect(find.text('Song 1'), findsOneWidget);
    expect(find.text('Song 2'), findsOneWidget);
    expect(find.text('Song 3'), findsOneWidget);

    await tester.tap(find.text('Song 3'));
    await tester.pump();

    expect(engine.loaded.last, '/music/3.mp3');
  });

  testWidgets('remove button removes the song from the queue', (tester) async {
    final container = await pumpPanel(tester);
    await container.read(playerControllerProvider.notifier).playQueue(songs, 0);
    await tester.pump();

    await tester.tap(find.byTooltip('Remove from queue').first);
    await tester.pump();

    expect(find.text('Song 1'), findsNothing);
    expect(engine.loaded.last, '/music/2.mp3');
  });

  testWidgets('clear empties the queue', (tester) async {
    final container = await pumpPanel(tester);
    await container.read(playerControllerProvider.notifier).playQueue(songs, 0);
    await tester.pump();

    await tester.tap(find.text('Clear'));
    await tester.pump();

    expect(find.text('Queue is empty'), findsOneWidget);
  });
}