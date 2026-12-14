import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/state_views.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) => const EmptyState(
        icon: Icons.library_music_rounded,
        title: 'Your library is empty',
        message: 'Songs, albums, artists, favorites and history will live here.',
      );
}