import 'package:material_ui/material_ui.dart';

import '../features/home/presentation/home_screen.dart';
import '../features/library/presentation/library_screen.dart';
import '../features/playlists/presentation/playlists_screen.dart';
import '../features/search/presentation/search_screen.dart';
import '../features/settings/presentation/settings_screen.dart';

class MelodyDestination {
  const MelodyDestination({
    required this.label,
    required this.path,
    required this.icon,
    required this.selectedIcon,
    required this.builder,
  });

  final String label;
  final String path;
  final IconData icon;
  final IconData selectedIcon;
  final WidgetBuilder builder;
}

final List<MelodyDestination> melodyDestinations = [
  MelodyDestination(
    label: 'Home',
    path: '/home',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
    builder: (_) => const HomeScreen(),
  ),
  MelodyDestination(
    label: 'Search',
    path: '/search',
    icon: Icons.search,
    selectedIcon: Icons.search_rounded,
    builder: (_) => const SearchScreen(),
  ),
  MelodyDestination(
    label: 'Library',
    path: '/library',
    icon: Icons.library_music_outlined,
    selectedIcon: Icons.library_music_rounded,
    builder: (_) => const LibraryScreen(),
  ),
  MelodyDestination(
    label: 'Playlists',
    path: '/playlists',
    icon: Icons.queue_music_outlined,
    selectedIcon: Icons.queue_music_rounded,
    builder: (_) => const PlaylistsScreen(),
  ),
  MelodyDestination(
    label: 'Settings',
    path: '/settings',
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings_rounded,
    builder: (_) => const SettingsScreen(),
  ),
];