import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/state_views.dart';

class PlaylistsScreen extends StatelessWidget {
  const PlaylistsScreen({super.key});

  @override
  Widget build(BuildContext context) => const EmptyState(
        icon: Icons.queue_music_rounded,
        title: 'No playlists yet',
        message: 'Playlist management arrives in Phase 2.',
      );
}