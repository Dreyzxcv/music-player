import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/spacing.dart';
import '../../../core/widgets/artwork.dart';
import '../../../core/widgets/state_views.dart';
import '../../favorites/application/favorites_providers.dart';
import '../../favorites/presentation/favorite_button.dart';
import '../../history/application/history_providers.dart';
import '../application/library_providers.dart';
import '../domain/library_collections.dart';
import '../domain/library_song.dart';
import 'collection_screen.dart';
import 'library_song_tile.dart';

enum LibraryView {
  all('All songs'),
  liked('Liked songs'),
  albums('Albums'),
  artists('Artists'),
  genres('Genres'),
  added('Recently added'),
  played('Recently played');

  const LibraryView(this.label);
  final String label;
}

final libraryViewProvider =
    NotifierProvider<LibraryViewChoice, LibraryView>(LibraryViewChoice.new);

class LibraryViewChoice extends Notifier<LibraryView> {
  @override
  LibraryView build() => LibraryView.all;

  void set(LibraryView value) => state = value;
}

/// True when the albums and artists views list liked entries only.
final likedCollectionsOnlyProvider =
    NotifierProvider<LikedCollectionsOnly, bool>(LikedCollectionsOnly.new);

class LikedCollectionsOnly extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songs = ref.watch(songsProvider);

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
        final view = ref.watch(libraryViewProvider);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(Spacing.sm),
              child: Wrap(
                spacing: Spacing.sm,
                runSpacing: Spacing.sm,
                children: [
                  for (final v in LibraryView.values)
                    ChoiceChip(
                      label: Text(v.label),
                      selected: v == view,
                      onSelected: (_) =>
                          ref.read(libraryViewProvider.notifier).set(v),
                    ),
                ],
              ),
            ),
            Expanded(child: _content(ref, view, list)),
          ],
        );
      },
    );
  }

  Widget _content(WidgetRef ref, LibraryView view, List<LibrarySong> list) {
    switch (view) {
      case LibraryView.all:
        return _songList(list);
      case LibraryView.liked:
        final liked = ref.watch(favoriteSongIdsProvider).value ?? const <int>{};
        final visible = list.where((s) => liked.contains(s.id)).toList();
        return visible.isEmpty
            ? const EmptyState(
                icon: Icons.favorite_border_rounded,
                title: 'No liked songs yet',
                message: 'Tap the heart on a song to add it here.',
              )
            : _songList(visible);
      case LibraryView.added:
        return _songList(recentlyAdded(list));
      case LibraryView.played:
        final stats = ref.watch(songStatsProvider);
        final visible = recentlyPlayed(list, stats.value ?? const []);
        if (stats.isLoading) return const LoadingState();
        return visible.isEmpty
            ? const EmptyState(
                icon: Icons.history_rounded,
                title: 'Nothing played yet',
                message: 'Songs show up after 30 seconds of listening.',
              )
            : _songList(visible);
      case LibraryView.albums:
        return _CollectionList(list, CollectionKind.album);
      case LibraryView.artists:
        return _CollectionList(list, CollectionKind.artist);
      case LibraryView.genres:
        return _CollectionList(list, CollectionKind.genre);
    }
  }

  Widget _songList(List<LibrarySong> songs) => ListView.builder(
        itemCount: songs.length,
        itemExtent: 64,
        itemBuilder: (_, i) => LibrarySongTile(songs: songs, index: i),
      );
}

class _CollectionList extends ConsumerWidget {
  const _CollectionList(this.songs, this.kind);

  final List<LibrarySong> songs;
  final CollectionKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = groupSongs(songs, kind);
    if (all.isEmpty) {
      return EmptyState(
        icon: Icons.album_rounded,
        title: 'No ${kind.plural} found',
        message: 'Your files have no tags for this.',
      );
    }

    final type = kind.favoriteType;
    final likedOnly = type != null && ref.watch(likedCollectionsOnlyProvider);
    var items = all;
    if (type != null && likedOnly) {
      final liked =
          ref.watch(favoriteIdsProvider(type)).value ?? const <int>{};
      items = all.where((c) => liked.contains(c.favoriteId(kind))).toList();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (type != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.sm),
            child: FilterChip(
              label: const Text('Liked only'),
              selected: likedOnly,
              onSelected: ref.read(likedCollectionsOnlyProvider.notifier).set,
            ),
          ),
        Expanded(
          child: items.isEmpty
              ? EmptyState(
                  icon: Icons.favorite_border_rounded,
                  title: 'No liked ${kind.plural} yet',
                  message: 'Tap the heart to add one.',
                )
              : ListView.builder(
                  itemCount: items.length,
                  itemExtent: 64,
                  itemBuilder: (context, i) => _tile(context, items[i]),
                ),
        ),
      ],
    );
  }

  Widget _tile(BuildContext context, SongCollection c) {
    final type = kind.favoriteType;
    final id = c.favoriteId(kind);

    return ListTile(
      leading: Artwork(
        path: c.artworkPath,
        size: 44,
        icon: switch (kind) {
          CollectionKind.album => Icons.album_rounded,
          CollectionKind.artist => Icons.person_rounded,
          CollectionKind.genre => Icons.category_rounded,
        },
      ),
      title: Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: c.subtitle == null
          ? null
          : Text(c.subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: type == null || id == null
          ? null
          : FavoriteButton.of(type: type, id: id),
      onTap: () => openCollection(context, kind, c),
    );
  }
}
