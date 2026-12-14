import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/colors.dart';
import '../../../app/theme/spacing.dart';
import '../../../core/widgets/state_views.dart';
import '../../player/application/player_controller.dart';
import '../application/online_providers.dart';
import '../domain/music_provider.dart';

class OnlineResults extends ConsumerWidget {
  const OnlineResults({super.key, required this.text});

  /// What is in the search box, searched again when the kind changes.
  final String Function() text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final search = ref.watch(onlineSearchProvider);
    final source = ref.watch(musicProviderProvider).sourceName;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
          child: Wrap(
            spacing: Spacing.sm,
            children: [
              for (final kind in OnlineKind.values)
                ChoiceChip(
                  label: Text(kind.label),
                  selected: kind == search.kind,
                  onSelected: (_) => ref
                      .read(onlineSearchProvider.notifier)
                      .search(text(), kind: kind),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(Spacing.md),
          child: Text(
            'Results from $source open in YouTube Music. They do not play '
            'inside MELODY.',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: MelodyColors.textSecondary),
          ),
        ),
        Expanded(child: _body(ref, search, source)),
      ],
    );
  }

  Widget _body(WidgetRef ref, OnlineSearchState search, String source) {
    if (search.isLoading) return const LoadingState();
    final error = search.error;
    if (error != null) {
      return ErrorState(
        message: error,
        onRetry: () =>
            ref.read(onlineSearchProvider.notifier).search(search.query),
      );
    }
    final results = search.results;
    if (results == null) {
      return EmptyState(
        icon: Icons.travel_explore_rounded,
        title: 'Search $source',
        message: 'Type something and press Enter.',
      );
    }
    if (results.isEmpty) {
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: 'No results',
        message: 'Nothing matches "${search.query}".',
      );
    }
    return ListView.builder(
      itemCount: results.length,
      itemBuilder: (context, i) => _OnlineTile(results[i], source),
    );
  }
}

class _OnlineTile extends ConsumerWidget {
  const _OnlineTile(this.item, this.source);

  final OnlineItem item;
  final String source;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    // Two things playing at once is never wanted.
    if (ref.read(playerControllerProvider).isPlaying) {
      await ref.read(playerControllerProvider.notifier).togglePlayPause();
    }
    var opened = false;
    try {
      final url = ref.read(musicProviderProvider).linkFor(item);
      opened = await ref.read(linkOpenerProvider)(url);
    } catch (_) {
      opened = false;
    }
    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not open the link.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = item.thumbnailUrl;
    final icon = switch (item.kind) {
      OnlineKind.song => Icons.music_note_rounded,
      OnlineKind.artist => Icons.person_rounded,
      OnlineKind.playlist => Icons.queue_music_rounded,
    };
    final placeholder = Icon(icon, color: MelodyColors.textSecondary);

    return ListTile(
      leading: SizedBox(
        width: 64,
        height: 44,
        child: url == null
            ? placeholder
            : ClipRRect(
                borderRadius: BorderRadius.circular(Spacing.sm),
                child: Image.network(
                  url,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => placeholder,
                ),
              ),
      ),
      title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        item.subtitle == null ? source : '$source · ${item.subtitle}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(Icons.open_in_new_rounded),
      onTap: () => _open(context, ref),
    );
  }
}
