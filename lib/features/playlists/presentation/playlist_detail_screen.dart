import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/song_row.dart';
import '../../../core/widgets/state_views.dart';
import '../../player/application/player_controller.dart';
import '../application/playlists_providers.dart';
import '../domain/playlist.dart';
import 'playlist_dialogs.dart';

enum _PlaylistAction { rename, delete }

class PlaylistDetailScreen extends ConsumerWidget {
  const PlaylistDetailScreen({super.key, required this.playlistId});

  final int playlistId;

  Future<void> _onAction(
    BuildContext context,
    WidgetRef ref,
    _PlaylistAction action,
    String name,
  ) async {
    final repo = ref.read(playlistsRepositoryProvider);
    switch (action) {
      case _PlaylistAction.rename:
        final newName = await askPlaylistName(
          context,
          title: 'Rename playlist',
          initial: name,
        );
        if (newName != null) await repo.rename(playlistId, newName);
      case _PlaylistAction.delete:
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Delete playlist?'),
            content: Text('"$name" will be removed. Your songs stay.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Delete'),
              ),
            ],
          ),
        );
        if (confirmed != true || !context.mounted) return;
        Navigator.of(context).pop();
        await repo.delete(playlistId);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(
      playlistsProvider.select(
        (v) => v.value?.where((p) => p.id == playlistId).firstOrNull?.name,
      ),
    );
    final entries = ref.watch(playlistEntriesProvider(playlistId));
    final songs = [
      for (final e in entries.value ?? const <PlaylistEntry>[]) e.song,
    ];
    final firstPlayable = songs.indexWhere((s) => !s.isMissing);

    return Scaffold(
      appBar: AppBar(
        title: Text(name ?? 'Playlist'),
        actions: [
          IconButton(
            tooltip: 'Play playlist',
            onPressed: firstPlayable < 0
                ? null
                : () => ref
                    .read(playerControllerProvider.notifier)
                    .playQueue(songs, firstPlayable),
            icon: const Icon(Icons.play_arrow_rounded),
          ),
          PopupMenuButton<_PlaylistAction>(
            tooltip: 'Playlist options',
            onSelected: (a) => _onAction(context, ref, a, name ?? ''),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: _PlaylistAction.rename,
                child: Text('Rename'),
              ),
              PopupMenuItem(
                value: _PlaylistAction.delete,
                child: Text('Delete'),
              ),
            ],
          ),
        ],
      ),
      body: entries.when(
        loading: () => const LoadingState(),
        error: (error, _) => ErrorState(
          message: 'Could not load this playlist.\n$error',
          onRetry: () =>
              ref.invalidate(playlistEntriesProvider(playlistId)),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.music_note_rounded,
              title: 'This playlist is empty',
              message: 'Use the menu on a library song to add it.',
            );
          }
          final currentId = ref.watch(
            playerControllerProvider.select((s) => s.current?.id),
          );
          return ListView.builder(
            itemCount: list.length,
            itemExtent: 64,
            itemBuilder: (context, i) {
              final s = list[i].song;
              return SongRow(
                title: s.title,
                subtitle:
                    s.album == null ? s.artist : '${s.artist} · ${s.album}',
                durationMs: s.durationMs,
                isMissing: s.isMissing,
                isCurrent: s.id == currentId,
                onTap: () => ref
                    .read(playerControllerProvider.notifier)
                    .playQueue(songs, i),
                action: IconButton(
                  tooltip: 'Remove from playlist',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => ref
                      .read(playlistsRepositoryProvider)
                      .removeEntry(list[i].entryId),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
