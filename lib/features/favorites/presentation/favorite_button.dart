import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/colors.dart';
import '../../../data/database/tables/enums.dart';
import '../application/favorites_providers.dart';

class FavoriteButton extends ConsumerWidget {
  const FavoriteButton({super.key, required int songId})
      : type = FavoriteType.song,
        id = songId;

  /// For albums and artists.
  const FavoriteButton.of({super.key, required this.type, required this.id});

  final FavoriteType type;
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = type == FavoriteType.song
        ? ref.watch(favoriteSongIdsProvider)
        : ref.watch(favoriteIdsProvider(type));
    final liked = ids.value?.contains(id) ?? false;

    return IconButton(
      tooltip: liked ? 'Unlike' : 'Like',
      visualDensity: VisualDensity.compact,
      color: liked
          ? Theme.of(context).colorScheme.primary
          : MelodyColors.textSecondary,
      icon: Icon(
        liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      ),
      onPressed: () async {
        final messenger = ScaffoldMessenger.of(context);
        try {
          await ref
              .read(favoritesRepositoryProvider)
              .setFavorite(type, id, isFavorite: !liked);
        } catch (_) {
          messenger.showSnackBar(
            const SnackBar(content: Text('Could not update your likes.')),
          );
        }
      },
    );
  }
}
