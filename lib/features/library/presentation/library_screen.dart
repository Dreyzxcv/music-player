import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/song_row.dart';
import '../../../core/widgets/state_views.dart';
import '../../player/application/player_controller.dart';
import '../application/library_providers.dart';
import '../domain/library_song.dart';

enum _RowAction { playNext, addToQueue }

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  void _onAction(
    BuildContext context,
    WidgetRef ref,
    _RowAction action,
    LibrarySong song,
  ) {
    final player = ref.read(playerControllerProvider.notifier);
    final message = switch (action) {
      _RowAction.playNext => 'Playing next',
      _RowAction.addToQueue => 'Added to queue',
    };
    switch (action) {
      case _RowAction.playNext:
        player.playNext(song);
      case _RowAction.addToQueue:
        player.addToQueue(song);
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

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
              action: PopupMenuButton<_RowAction>(
                tooltip: 'More',
                enabled: !s.isMissing,
                icon: const Icon(Icons.more_vert_rounded),
                onSelected: (a) => _onAction(context, ref, a, s),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: _RowAction.playNext,
                    child: Text('Play next'),
                  ),
                  PopupMenuItem(
                    value: _RowAction.addToQueue,
                    child: Text('Add to queue'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}