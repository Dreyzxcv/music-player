import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/state_views.dart';
import '../../favorites/presentation/favorite_button.dart';
import '../../player/application/player_controller.dart';
import '../application/library_providers.dart';
import '../domain/library_collections.dart';
import 'library_song_tile.dart';

void openCollection(
  BuildContext context,
  CollectionKind kind,
  SongCollection collection,
) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => CollectionScreen(
        kind: kind,
        collectionKey: collection.key,
        title: collection.title,
      ),
    ),
  );
}

/// The songs of one album, artist or genre.
class CollectionScreen extends ConsumerWidget {
  const CollectionScreen({
    super.key,
    required this.kind,
    required this.collectionKey,
    required this.title,
  });

  final CollectionKind kind;
  final String collectionKey;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library = ref.watch(songsProvider).value ?? const [];
    final collection = groupSongs(library, kind)
        .where((c) => c.key == collectionKey)
        .firstOrNull;
    final songs = collection?.songs ?? const [];
    final type = kind.favoriteType;
    final favoriteId = collection?.favoriteId(kind);
    final first = songs.indexWhere((s) => !s.isMissing);

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (type != null && favoriteId != null)
            FavoriteButton.of(type: type, id: favoriteId),
          IconButton(
            tooltip: 'Play all',
            onPressed: first < 0
                ? null
                : () => ref
                    .read(playerControllerProvider.notifier)
                    .playQueue(songs, first),
            icon: const Icon(Icons.play_arrow_rounded),
          ),
        ],
      ),
      body: songs.isEmpty
          ? const EmptyState(
              icon: Icons.music_note_rounded,
              title: 'Nothing here anymore',
            )
          : ListView.builder(
              itemExtent: 64,
              itemCount: songs.length,
              itemBuilder: (_, i) => LibrarySongTile(songs: songs, index: i),
            ),
    );
  }
}
