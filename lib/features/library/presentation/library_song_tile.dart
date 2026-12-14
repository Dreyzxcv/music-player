import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/song_row.dart';
import '../../favorites/presentation/favorite_button.dart';
import '../../player/application/player_controller.dart';
import '../../playlists/presentation/playlist_dialogs.dart';
import '../application/library_providers.dart';
import '../domain/library_song.dart';

enum _RowAction { playNext, addToQueue, addToPlaylist, remove }

/// A library song with like button and menu. Tapping it queues [songs].
class LibrarySongTile extends ConsumerWidget {
  const LibrarySongTile({super.key, required this.songs, required this.index});

  final List<LibrarySong> songs;
  final int index;

  Future<void> _onAction(
    BuildContext context,
    WidgetRef ref,
    _RowAction action,
    LibrarySong song,
  ) async {
    final player = ref.read(playerControllerProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    void notify(String message) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));

    switch (action) {
      case _RowAction.playNext:
        player.playNext(song);
        notify('Playing next');
      case _RowAction.addToQueue:
        player.addToQueue(song);
        notify('Added to queue');
      case _RowAction.addToPlaylist:
        await showAddToPlaylist(context, ref, song);
      case _RowAction.remove:
        final repo = ref.read(libraryRepositoryProvider);
        if (!await _confirmRemove(context, song)) return;
        try {
          // The row may be gone once the song is, so nothing below uses ref.
          await repo.removeSong(song.id);
          await player.removeSongs({song.id});
          notify('Removed from library');
        } catch (_) {
          notify('Could not remove the song.');
        }
    }
  }

  Future<bool> _confirmRemove(BuildContext context, LibrarySong song) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove from library?'),
        content: Text(
          '"${song.title}" will also leave your playlists, liked songs, queue '
          'and history. The file is not deleted, and it comes back if its '
          'folder is scanned again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final song = songs[index];
    final isCurrent = ref.watch(
      playerControllerProvider.select((s) => s.current?.id == song.id),
    );

    return SongRow(
      title: song.title,
      subtitle: song.album == null
          ? song.artist
          : '${song.artist} · ${song.album}',
      durationMs: song.durationMs,
      artworkPath: song.artworkPath,
      isMissing: song.isMissing,
      isCurrent: isCurrent,
      onTap: () => ref
          .read(playerControllerProvider.notifier)
          .playQueue(songs, index),
      action: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FavoriteButton(songId: song.id),
          PopupMenuButton<_RowAction>(
            tooltip: 'More',
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (a) => _onAction(context, ref, a, song),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: _RowAction.playNext,
                enabled: !song.isMissing,
                child: const Text('Play next'),
              ),
              PopupMenuItem(
                value: _RowAction.addToQueue,
                enabled: !song.isMissing,
                child: const Text('Add to queue'),
              ),
              const PopupMenuItem(
                value: _RowAction.addToPlaylist,
                child: Text('Add to playlist'),
              ),
              const PopupMenuItem(
                value: _RowAction.remove,
                child: Text('Remove from library'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
