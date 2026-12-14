import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/colors.dart';
import '../application/favorites_providers.dart';

class FavoriteButton extends ConsumerWidget {
  const FavoriteButton({super.key, required this.songId});

  final int songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final liked = ref.watch(
      favoriteSongIdsProvider.select((v) => v.value?.contains(songId) ?? false),
    );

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
              .setSongFavorite(songId, isFavorite: !liked);
        } catch (_) {
          messenger.showSnackBar(
            const SnackBar(content: Text('Could not update liked songs.')),
          );
        }
      },
    );
  }
}
