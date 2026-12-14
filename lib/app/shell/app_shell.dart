import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/breakpoints.dart';
import '../../features/player/application/queue_panel_provider.dart';
import '../../features/player/presentation/player_bar.dart';
import '../../features/player/presentation/queue_panel.dart';
import '../destinations.dart';
import 'sidebar.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _select(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queueOpen = ref.watch(queuePanelOpenProvider);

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
                      if (queueOpen) ...[
                        const VerticalDivider(width: 1),
                        SizedBox(
                          width: 340,
                          child: QueuePanel(
                            onClose:
                                ref.read(queuePanelOpenProvider.notifier).close,
                          ),
                        ),
                      ],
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