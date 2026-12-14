import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/song_row.dart';
import '../../../core/widgets/state_views.dart';
import '../../player/application/player_controller.dart';
import '../application/library_providers.dart';

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songs = ref.watch(songsProvider);
    final currentId =
        ref.watch(playerControllerProvider.select((s) => s.current?.id));

    return songs.when(
      loading: () => const LoadingState(),
      error: (error, _) => ErrorState(
        message: 'Could not load your library.\n$error',
        onRetry: () => ref.invalidate(songsProvider),
      ),
      data: (list) {
        if (list.isEmpty) {
          return const EmptyState(
            icon: Icons.library_music_rounded,
            title: 'Your library is empty',
            message: 'Add a music folder in Settings to import your songs.',
          );
        }
        return ListView.builder(
          itemCount: list.length,
          itemExtent: 64,
          itemBuilder: (context, i) {
            final s = list[i];
            return SongRow(
              title: s.title,
              subtitle: s.album == null ? s.artist : '${s.artist} · ${s.album}',
              durationMs: s.durationMs,
              isMissing: s.isMissing,
              isCurrent: s.id == currentId,
              onTap: () => ref
                  .read(playerControllerProvider.notifier)
                  .playQueue(list, i),
            );
          },
        );
      },
    );
  }
}