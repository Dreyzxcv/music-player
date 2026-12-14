import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/colors.dart';
import '../../../app/theme/spacing.dart';
import '../../../core/widgets/song_row.dart';
import '../../../core/widgets/state_views.dart';
import '../application/player_controller.dart';
import '../application/queue_panel_provider.dart';

const double _rowExtent = 64;

class QueuePanel extends ConsumerStatefulWidget {
  const QueuePanel({super.key, this.onClose});

  final VoidCallback? onClose;

  @override
  ConsumerState<QueuePanel> createState() => _QueuePanelState();
}

class _QueuePanelState extends ConsumerState<QueuePanel> {
  late final ScrollController _scroll;

  @override
  void initState() {
    super.initState();
    // Open scrolled to the playing track (one earlier row stays visible).
    final current = ref.read(playerControllerProvider).currentIndex ?? 0;
    _scroll = ScrollController(
      initialScrollOffset: max(0, current - 1) * _rowExtent,
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final queue = ref.watch(playerControllerProvider.select((s) => s.queue));
    final currentIndex =
        ref.watch(playerControllerProvider.select((s) => s.currentIndex));
    final controller = ref.read(playerControllerProvider.notifier);

    return Material(
      color: MelodyColors.surface,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Spacing.md,
              Spacing.sm,
              Spacing.sm,
              Spacing.sm,
            ),
            child: Row(
              children: [
                Text('Queue', style: Theme.of(context).textTheme.titleMedium),
                const Spacer(),
                if (queue.isNotEmpty)
                  TextButton(
                    onPressed: controller.clearQueue,
                    child: const Text('Clear'),
                  ),
                if (widget.onClose != null)
                  IconButton(
                    tooltip: 'Close queue',
                    onPressed: widget.onClose,
                    icon: const Icon(Icons.close_rounded),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: queue.isEmpty
                ? const EmptyState(
                    icon: Icons.queue_music_rounded,
                    title: 'Queue is empty',
                    message: 'Play a song from your library to start a queue.',
                  )
                : ReorderableListView.builder(
                    scrollController: _scroll,
                    itemExtent: _rowExtent,
                    itemCount: queue.length,
                    onReorderItem: controller.moveInQueue,
                    itemBuilder: (context, i) {
                      final s = queue[i];
                      return SongRow(
                        key: ValueKey('queue-$i'),
                        title: s.title,
                        subtitle: s.artist,
                        artworkPath: s.artworkPath,
                        durationMs: s.durationMs,
                        isMissing: s.isMissing,
                        isCurrent: i == currentIndex,
                        onTap: () => controller.playAt(i),
                        action: IconButton(
                          tooltip: 'Remove from queue',
                          onPressed: () => controller.removeFromQueue(i),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class QueueToggleButton extends ConsumerWidget {
  const QueueToggleButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = ref.watch(queuePanelOpenProvider);
    return IconButton(
      tooltip: 'Queue',
      color: open
          ? Theme.of(context).colorScheme.primary
          : MelodyColors.textSecondary,
      onPressed: ref.read(queuePanelOpenProvider.notifier).toggle,
      icon: const Icon(Icons.queue_music_rounded),
    );
  }
}

/// Mobile: the queue opens as a bottom sheet.
Future<void> showQueueSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.7,
      child: const QueuePanel(),
    ),
  );
}