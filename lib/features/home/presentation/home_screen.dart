import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/state_views.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => const EmptyState(
        icon: Icons.home_rounded,
        title: 'Welcome to MELODY',
        message: 'Add a music folder to get started. Library import arrives in Phase 2.',
      );
}