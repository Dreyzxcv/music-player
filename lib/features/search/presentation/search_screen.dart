import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/spacing.dart';
import '../../../core/widgets/artwork.dart';
import '../../../core/widgets/state_views.dart';
import '../../library/application/library_providers.dart';
import '../../library/domain/library_collections.dart';
import '../../library/domain/library_song.dart';
import '../../library/presentation/collection_screen.dart';
import '../../library/presentation/library_song_tile.dart';
import '../../playlists/application/playlists_providers.dart';
import '../../playlists/domain/playlist.dart';
import '../../playlists/presentation/playlist_detail_screen.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  static const _debounce = Duration(milliseconds: 250);

  final _text = TextEditingController();
  Timer? _timer;
  String _query = '';

  @override
  void dispose() {
    _timer?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _timer?.cancel();
    _timer = Timer(_debounce, () => setState(() => _query = value.trim()));
  }

  void _clear() {
    _timer?.cancel();
    _text.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final songs = ref.watch(songsProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(Spacing.md),
          child: TextField(
            controller: _text,
            onChanged: _onChanged,
            decoration: InputDecoration(
              hintText: 'Songs, artists, albums or playlists',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: IconButton(
                tooltip: 'Clear search',
                onPressed: _clear,
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ),
        ),
        Expanded(
          child: songs.when(
            loading: () => const LoadingState(),
            error: (error, _) => ErrorState(
              message: 'Could not search your library.\n$error',
              onRetry: () => ref.invalidate(songsProvider),
            ),
            data: _results,
          ),
        ),
      ],
    );
  }

  Widget _results(List<LibrarySong> library) {
    if (_query.isEmpty) {
      return const EmptyState(
        icon: Icons.search_rounded,
        title: 'Search your music',
      );
    }

    final songs = searchSongs(library, _query);
    final albums = [
      for (final c in groupSongs(library, CollectionKind.album))
        if (matchesQuery('${c.title} ${c.subtitle}', _query)) c,
    ];
    final artists = [
      for (final c in groupSongs(library, CollectionKind.artist))
        if (matchesQuery(c.title, _query)) c,
    ];
    final allPlaylists =
        ref.watch(playlistsProvider).value ?? const <PlaylistSummary>[];
    final playlists = [
      for (final p in allPlaylists)
        if (matchesQuery(p.name, _query)) p,
    ];

    final rows = <Widget Function(BuildContext)>[
      if (artists.isNotEmpty) ...[
        (_) => const _Header('Artists'),
        for (final c in artists)
          (context) => _tile(context, CollectionKind.artist, c),
      ],
      if (albums.isNotEmpty) ...[
        (_) => const _Header('Albums'),
        for (final c in albums)
          (context) => _tile(context, CollectionKind.album, c),
      ],
      if (playlists.isNotEmpty) ...[
        (_) => const _Header('Playlists'),
        for (final p in playlists)
          (context) => ListTile(
                leading: const Icon(Icons.queue_music_rounded),
                title: Text(p.name),
                subtitle: Text(songCount(p.trackCount)),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PlaylistDetailScreen(playlistId: p.id),
                  ),
                ),
              ),
      ],
      if (songs.isNotEmpty) ...[
        (_) => const _Header('Songs'),
        for (var i = 0; i < songs.length; i++)
          (_) => LibrarySongTile(songs: songs, index: i),
      ],
    ];

    if (rows.isEmpty) {
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: 'No results',
        message: 'Nothing matches "$_query".',
      );
    }
    return ListView.builder(
      itemCount: rows.length,
      itemBuilder: (context, i) => rows[i](context),
    );
  }

  Widget _tile(BuildContext context, CollectionKind kind, SongCollection c) =>
      ListTile(
        leading: Artwork(
          path: c.artworkPath,
          size: 44,
          icon: kind == CollectionKind.album
              ? Icons.album_rounded
              : Icons.person_rounded,
        ),
        title: Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: c.subtitle == null ? null : Text(c.subtitle!),
        onTap: () => openCollection(context, kind, c),
      );
}

class _Header extends StatelessWidget {
  const _Header(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(
          Spacing.md,
          Spacing.md,
          Spacing.md,
          Spacing.xs,
        ),
        child: Text(label, style: Theme.of(context).textTheme.titleMedium),
      );
}
