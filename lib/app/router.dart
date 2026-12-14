import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'destinations.dart';
import 'shell/app_shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: melodyDestinations.first.path,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          for (final d in melodyDestinations)
            StatefulShellBranch(
              routes: [
                GoRoute(path: d.path, builder: (context, state) => d.builder(context)),
              ],
            ),
        ],
      ),
    ],
  );
});