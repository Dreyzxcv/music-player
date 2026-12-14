import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:melody/app/melody_app.dart';

void main() {
  testWidgets('narrow layout shows bottom nav and switches tabs',
      (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MelodyApp()));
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

    await tester.pumpWidget(const ProviderScope(child: MelodyApp()));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('MELODY'), findsOneWidget);
    expect(find.text('Nothing playing'), findsOneWidget);
  });
}