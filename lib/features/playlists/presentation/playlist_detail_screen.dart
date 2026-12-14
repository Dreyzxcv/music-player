import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/colors.dart';
import '../../../app/theme/spacing.dart';
import '../../../core/widgets/song_row.dart';
import '../../../core/widgets/state_views.dart';
import '../../player/application/player_controller.dart';
import '../application/playlists_providers.dart';
import '../domain/playlist.dart';
import 'playlist_dialogs.dart';

enum _PlaylistAction { rename, describe, duplicate, delete }

class PlaylistDetailScreen extends ConsumerWidget {
  const PlaylistDetailScreen({super.key, required this.playlistId});

  final int playlistId;

  Future<void> _onAction(
    BuildContext context,
    WidgetRef ref,
    _PlaylistAction action,
    String name,
    String description,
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
      case _PlaylistAction.describe:
        final text = await askPlaylistDescription(
          context,
          initial: description,
        );
        if (text != null) await repo.setDescription(playlistId, text);
      case _PlaylistAction.duplicate:
        final messenger = ScaffoldMessenger.of(context);
        await repo.duplicate(playlistId);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('Playlist duplicated')));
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
    final summary = ref.watch(
      playlistsProvider.select(
        (v) => v.value?.where((p) => p.id == playlistId).firstOrNull,
      ),
    );
    final name = summary?.name;
    final description = summary?.description;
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
            onSelected: (a) =>
                _onAction(context, ref, a, name ?? '', description ?? ''),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: _PlaylistAction.rename,
                child: Text('Rename'),
              ),
              PopupMenuItem(
                value: _PlaylistAction.describe,
                child: Text('Edit description'),
              ),
              PopupMenuItem(
                value: _PlaylistAction.duplicate,
                child: Text('Duplicate'),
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
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (description != null)
                Padding(
                  padding: const EdgeInsets.all(Spacing.md),
                  child: Text(
                    description,
                    style: const TextStyle(color: MelodyColors.textSecondary),
                  ),
                ),
              Expanded(
                child: ReorderableListView.builder(
                  // Explicit handles, so the desktop default does not
                  // overlap the remove button.
                  buildDefaultDragHandles: false,
                  itemExtent: 64,
                  itemCount: list.length,
                  onReorderItem: (from, to) => ref
                      .read(playlistsRepositoryProvider)
                      .moveEntry(playlistId, from, to),
                  itemBuilder: (context, i) {
                    final s = list[i].song;
                    return SongRow(
                      key: ValueKey(list[i].entryId),
                      title: s.title,
                      subtitle: s.album == null
                          ? s.artist
                          : '${s.artist} · ${s.album}',
                      durationMs: s.durationMs,
                      artworkPath: s.artworkPath,
                      isMissing: s.isMissing,
                      isCurrent: s.id == currentId,
                      onTap: () => ref
                          .read(playerControllerProvider.notifier)
                          .playQueue(songs, i),
                      action: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Remove from playlist',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => ref
                                .read(playlistsRepositoryProvider)
                                .removeEntry(list[i].entryId),
                          ),
                          ReorderableDragStartListener(
                            index: i,
                            child: const Padding(
                              padding: EdgeInsets.all(Spacing.sm),
                              child: Icon(Icons.drag_handle_rounded),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
