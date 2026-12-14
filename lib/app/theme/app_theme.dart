import 'package:material_ui/material_ui.dart';

import 'colors.dart';

ThemeData buildDarkTheme(Color accent) {
  final scheme = ColorScheme.fromSeed(
    seedColor: accent,
    brightness: Brightness.dark,
  ).copyWith(surface: MelodyColors.surface, primary: accent);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: MelodyColors.background,
    dividerColor: MelodyColors.outline,
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: MelodyColors.surface,
      indicatorColor: accent.withValues(alpha: 0.25),
    ),
  );
}