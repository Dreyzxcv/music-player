import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/colors.dart';
import '../../../app/theme/spacing.dart';
import '../../../core/widgets/artwork.dart';
import '../../../core/widgets/state_views.dart';
import '../../favorites/application/favorites_providers.dart';
import '../../history/application/history_providers.dart';
import '../../library/application/library_providers.dart';
import '../../library/domain/library_collections.dart';
import '../../library/domain/library_song.dart';
import '../../library/presentation/collection_screen.dart';
import '../../player/application/player_controller.dart';
import '../../playlists/application/playlists_providers.dart';
import '../../playlists/presentation/playlist_detail_screen.dart';

const _perSection = 8;
const double _cardWidth = 132;

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songs = ref.watch(songsProvider);

    return songs.when(
      loading: () => const LoadingState(),
      error: (error, _) => ErrorState(
        message: 'Could not load your library.\n$error',
        onRetry: () => ref.invalidate(songsProvider),
      ),
      data: (list) => list.isEmpty
          ? const EmptyState(
              icon: Icons.home_rounded,
              title: 'Welcome to MELODY',
              message: 'Add a music folder in Settings to get started.',
            )
          : _Dashboard(list),
    );
  }
}

class _Dashboard extends ConsumerWidget {
  const _Dashboard(this.library);

  final List<LibrarySong> library;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(songStatsProvider).value ?? const [];
    final liked = ref.watch(favoriteSongIdsProvider).value ?? const <int>{};
    final playlists = ref.watch(playlistsProvider).value ?? const [];
    final artists = topArtists(library, stats, limit: _perSection);

    return ListView(
      padding: const EdgeInsets.all(Spacing.md),
      children: [
        const _ContinueListening(),
        _SongSection(
          'Recently played',
          recentlyPlayed(library, stats, limit: _perSection),
        ),
        _SongSection(
          'Recently added',
          recentlyAdded(library, limit: _perSection),
        ),
        _SongSection(
          'Liked songs',
          library.where((s) => liked.contains(s.id)).take(_perSection).toList(),
        ),
        _SongSection(
          'Most played',
          mostPlayed(library, stats, limit: _perSection),
        ),
        if (artists.isNotEmpty)
          _Section(
            title: 'Your top artists',
            children: [
              for (final c in artists)
                _Card(
                  title: c.title,
                  subtitle: songCount(c.songs.length),
                  artworkPath: c.artworkPath,
                  icon: Icons.person_rounded,
                  onTap: () =>
                      openCollection(context, CollectionKind.artist, c),
                ),
            ],
          ),
        if (playlists.isNotEmpty)
          _Section(
            title: 'Playlists',
            children: [
              for (final p in playlists.take(_perSection))
                ActionChip(
                  avatar: const Icon(Icons.queue_music_rounded),
                  label: Text(p.name),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PlaylistDetailScreen(playlistId: p.id),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

/// The track loaded in the player, including one restored from last time.
class _ContinueListening extends ConsumerWidget {
  const _ContinueListening();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final song = ref.watch(playerControllerProvider.select((s) => s.current));
    final playing =
        ref.watch(playerControllerProvider.select((s) => s.isPlaying));
    if (song == null) return const SizedBox.shrink();

    return _Section(
      title: 'Continue listening',
      children: [
        Card(
          child: ListTile(
            leading: Artwork(path: song.artworkPath, size: 44),
            title: Text(
              song.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(song.artist),
            trailing: Icon(
              playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
            ),
            onTap: ref
                .read(playerControllerProvider.notifier)
                .togglePlayPause,
          ),
        ),
      ],
    );
  }
}

class _SongSection extends ConsumerWidget {
  const _SongSection(this.title, this.songs);

  final String title;
  final List<LibrarySong> songs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (songs.isEmpty) return const SizedBox.shrink();
    return _Section(
      title: title,
      children: [
        for (var i = 0; i < songs.length; i++)
          _Card(
            title: songs[i].title,
            subtitle: songs[i].artist,
            artworkPath: songs[i].artworkPath,
            onTap: songs[i].isMissing
                ? null
                : () => ref
                    .read(playerControllerProvider.notifier)
                    .playQueue(songs, i),
          ),
      ],
    );
  }
}

/// Cards wrap instead of scrolling sideways, which a desktop mouse cannot
/// easily do.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Spacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: Spacing.sm),
            Wrap(
              spacing: Spacing.md,
              runSpacing: Spacing.md,
              children: children,
            ),
          ],
        ),
      );
}

class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    required this.subtitle,
    this.artworkPath,
    this.icon = Icons.music_note_rounded,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final String? artworkPath;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SizedBox(
      width: _cardWidth,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Spacing.radius),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Artwork(path: artworkPath, size: _cardWidth, icon: icon),
            const SizedBox(height: Spacing.xs),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium,
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  text.bodySmall?.copyWith(color: MelodyColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
