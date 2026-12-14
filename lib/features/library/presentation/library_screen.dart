import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/song_row.dart';
import '../../../core/widgets/state_views.dart';
import '../../favorites/application/favorites_providers.dart';
import '../../favorites/presentation/favorite_button.dart';
import '../../player/application/player_controller.dart';
import '../../playlists/presentation/playlist_dialogs.dart';
import '../application/library_providers.dart';
import '../domain/library_song.dart';
import '../../../app/theme/spacing.dart';

enum _RowAction { playNext, addToQueue, addToPlaylist }

/// True when the library shows liked songs only.
final likedOnlyProvider =
    NotifierProvider<LikedOnly, bool>(LikedOnly.new);

class LikedOnly extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  void _onAction(
    BuildContext context,
    WidgetRef ref,
    _RowAction action,
    LibrarySong song,
  ) {
    if (action == _RowAction.addToPlaylist) {
      showAddToPlaylist(context, ref, song);
      return;
    }
    final player = ref.read(playerControllerProvider.notifier);
    final message = switch (action) {
      _RowAction.playNext => 'Playing next',
      _RowAction.addToQueue => 'Added to queue',
      _RowAction.addToPlaylist => '', // handled above
    };
    switch (action) {
      case _RowAction.playNext:
        player.playNext(song);
      case _RowAction.addToQueue:
        player.addToQueue(song);
      case _RowAction.addToPlaylist:
        break;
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
        final likedOnly = ref.watch(likedOnlyProvider);
        final liked = ref.watch(favoriteSongIdsProvider).value ?? const <int>{};
        final visible = likedOnly
            ? list.where((s) => liked.contains(s.id)).toList()
            : list;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(Spacing.sm),
              child: Wrap(
                spacing: Spacing.sm,
                children: [
                  ChoiceChip(
                    label: const Text('All songs'),
                    selected: !likedOnly,
                    onSelected: (_) =>
                        ref.read(likedOnlyProvider.notifier).set(false),
                  ),
                  ChoiceChip(
                    label: const Text('Liked songs'),
                    selected: likedOnly,
                    onSelected: (_) =>
                        ref.read(likedOnlyProvider.notifier).set(true),
                  ),
                ],
              ),
            ),
            Expanded(
              child: visible.isEmpty
                  ? const EmptyState(
                      icon: Icons.favorite_border_rounded,
                      title: 'No liked songs yet',
                      message: 'Tap the heart on a song to add it here.',
                    )
                  : ListView.builder(
                      itemCount: visible.length,
                      itemExtent: 64,
                      itemBuilder: (context, i) {
                        final s = visible[i];
                        return SongRow(
                          title: s.title,
                          subtitle: s.album == null
                              ? s.artist
                              : '${s.artist} · ${s.album}',
                          durationMs: s.durationMs,
                          isMissing: s.isMissing,
                          isCurrent: s.id == currentId,
                          onTap: () => ref
                              .read(playerControllerProvider.notifier)
                              .playQueue(visible, i),
                          action: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              FavoriteButton(songId: s.id),
                              PopupMenuButton<_RowAction>(
                                tooltip: 'More',
                                enabled: !s.isMissing,
                                icon: const Icon(Icons.more_vert_rounded),
                                onSelected: (a) =>
                                    _onAction(context, ref, a, s),
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: _RowAction.playNext,
                                    child: Text('Play next'),
                                  ),
                                  PopupMenuItem(
                                    value: _RowAction.addToQueue,
                                    child: Text('Add to queue'),
                                  ),
                                  PopupMenuItem(
                                    value: _RowAction.addToPlaylist,
                                    child: Text('Add to playlist'),
                                  ),
                                ],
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
    );
  }
}