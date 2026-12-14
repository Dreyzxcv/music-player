import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/colors.dart';
import '../application/player_controller.dart';
import '../domain/playback_state.dart';
import '../domain/repeat_mode.dart';
import 'package:material_ui/material_ui.dart' hide RepeatMode;

class PlayPauseButton extends ConsumerWidget {
  const PlayPauseButton({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status =
        ref.watch(playerControllerProvider.select((s) => s.status));
    final hasTrack =
        ref.watch(playerControllerProvider.select((s) => s.currentIndex != null));

    if (status == PlaybackStatus.loading) {
      return SizedBox(
        width: size,
        height: size,
        child: const Padding(
          padding: EdgeInsets.all(12),
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    final playing = status == PlaybackStatus.playing;
    return IconButton.filled(
      tooltip: playing ? 'Pause' : 'Play',
      iconSize: size * 0.6,
      constraints: BoxConstraints.tightFor(width: size, height: size),
      onPressed: hasTrack
          ? ref.read(playerControllerProvider.notifier).togglePlayPause
          : null,
      icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
    );
  }
}

class TransportControls extends ConsumerWidget {
  const TransportControls({super.key, this.compact = false});

  /// Compact mode shows only play/pause and next (mobile mini-player).
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasTrack =
        ref.watch(playerControllerProvider.select((s) => s.currentIndex != null));
    final shuffle = ref.watch(playerControllerProvider.select((s) => s.shuffle));
    final repeat = ref.watch(playerControllerProvider.select((s) => s.repeat));
    final controller = ref.read(playerControllerProvider.notifier);
    final accent = Theme.of(context).colorScheme.primary;

    final next = IconButton(
      tooltip: 'Next',
      onPressed: hasTrack ? controller.next : null,
      icon: const Icon(Icons.skip_next_rounded),
    );

    if (compact) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [const PlayPauseButton(size: 40), next],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: shuffle ? 'Shuffle on' : 'Shuffle off',
          visualDensity: VisualDensity.compact,
          color: shuffle ? accent : MelodyColors.textSecondary,
          onPressed: controller.toggleShuffle,
          icon: const Icon(Icons.shuffle_rounded),
        ),
        IconButton(
          tooltip: 'Previous',
          visualDensity: VisualDensity.compact,
          onPressed: hasTrack ? controller.previous : null,
          icon: const Icon(Icons.skip_previous_rounded),
        ),
        const PlayPauseButton(),
        IconButton(
          tooltip: 'Next',
          visualDensity: VisualDensity.compact,
          onPressed: hasTrack ? controller.next : null,
          icon: const Icon(Icons.skip_next_rounded),
        ),
        IconButton(
          tooltip: switch (repeat) {
            RepeatMode.off => 'Repeat off',
            RepeatMode.all => 'Repeat all',
            RepeatMode.one => 'Repeat one',
          },
          visualDensity: VisualDensity.compact,
          color: repeat == RepeatMode.off ? MelodyColors.textSecondary : accent,
          onPressed: controller.cycleRepeat,
          icon: Icon(
            repeat == RepeatMode.one
                ? Icons.repeat_one_rounded
                : Icons.repeat_rounded,
          ),
        ),
      ],
    );
  }
}