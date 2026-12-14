import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/spacing.dart';
import '../../../core/widgets/state_views.dart';
import '../application/playlists_providers.dart';
import '../domain/playlist.dart';
import 'playlist_detail_screen.dart';
import 'playlist_dialogs.dart';

class PlaylistsScreen extends ConsumerWidget {
  const PlaylistsScreen({super.key});

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final repo = ref.read(playlistsRepositoryProvider);
    final name = await askPlaylistName(context);
    if (name != null) await repo.create(name);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlists = ref.watch(playlistsProvider);
    final sort = ref.watch(playlistSortProvider);

    return playlists.when(
      loading: () => const LoadingState(),
      error: (error, _) => ErrorState(
        message: 'Could not load your playlists.\n$error',
        onRetry: () => ref.invalidate(playlistsProvider),
      ),
      data: (unsorted) {
        final list = sortPlaylists(unsorted, sort);
        return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(Spacing.md),
            child: Row(
              children: [
                FilledButton.icon(
                  onPressed: () => _create(context, ref),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('New playlist'),
                ),
                const Spacer(),
                PopupMenuButton<PlaylistSort>(
                  tooltip: 'Sort playlists',
                  icon: const Icon(Icons.sort_rounded),
                  initialValue: sort,
                  onSelected: ref.read(playlistSortProvider.notifier).set,
                  itemBuilder: (_) => [
                    for (final s in PlaylistSort.values)
                      PopupMenuItem(value: s, child: Text(s.label)),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? const EmptyState(
                    icon: Icons.queue_music_rounded,
                    title: 'No playlists yet',
                    message: 'Create one, then add songs from your library.',
                  )
                : ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (context, i) {
                      final p = list[i];
                      return ListTile(
                        leading: const Icon(Icons.queue_music_rounded),
                        title: Text(
                          p.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          p.trackCount == 1
                              ? '1 song'
                              : '${p.trackCount} songs',
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                PlaylistDetailScreen(playlistId: p.id),
                          ),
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
