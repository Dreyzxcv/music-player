import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:melody/app/melody_app.dart';
import 'package:melody/features/library/application/library_providers.dart';
import 'package:melody/features/library/domain/library_song.dart';
import 'package:melody/features/player/application/player_providers.dart';

import '../../support/fake_audio_engine.dart';

Widget app() => ProviderScope(
      overrides: [
        songsProvider.overrideWith(
          (ref) => Stream.value(const <LibrarySong>[]),
        ),
        audioEngineProvider.overrideWithValue(FakeAudioEngine()),
      ],
      child: const MelodyApp(),
    );

void main() {
  testWidgets('narrow layout shows bottom nav and switches tabs',
      (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    expect(find.text('Your library is empty'), findsOneWidget);
  });

  testWidgets('wide layout shows sidebar and player bar', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('MELODY'), findsOneWidget);
    expect(find.text('Nothing playing'), findsOneWidget);
  });
}