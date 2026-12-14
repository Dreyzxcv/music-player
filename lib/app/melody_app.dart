import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'router.dart';
import 'theme/app_theme.dart';
import 'theme/theme_providers.dart';

class MelodyApp extends ConsumerWidget {
  const MelodyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accent = ref.watch(accentColorProvider);
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'MELODY',
      debugShowCheckedModeBanner: false,
      theme: buildDarkTheme(accent),
      routerConfig: router,
    );
  }
}