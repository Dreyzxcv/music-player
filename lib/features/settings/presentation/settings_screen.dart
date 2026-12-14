import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/state_views.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => const EmptyState(
        icon: Icons.settings_rounded,
        title: 'Settings',
        message: 'Music folders, audio and appearance settings arrive in later phases.',
      );
}