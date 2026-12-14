import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/breakpoints.dart';
import '../../features/player/presentation/player_bar.dart';
import '../destinations.dart';
import 'sidebar.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _select(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (isDesktopWidth(constraints.maxWidth)) {
          return Scaffold(
            body: Column(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Sidebar(
                        selectedIndex: navigationShell.currentIndex,
                        onSelected: _select,
                      ),
                      Expanded(child: navigationShell),
                    ],
                  ),
                ),
                const Divider(height: 1),
                const PlayerBar(),
              ],
            ),
          );
        }

        return Scaffold(
          body: SafeArea(bottom: false, child: navigationShell),
          bottomNavigationBar: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const PlayerBar(compact: true),
              NavigationBar(
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: _select,
                destinations: [
                  for (final d in melodyDestinations)
                    NavigationDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon),
                      label: d.label,
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}