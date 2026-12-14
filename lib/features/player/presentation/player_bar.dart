import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/colors.dart';
import '../../../app/theme/spacing.dart';
import '../../favorites/presentation/favorite_button.dart';
import '../application/player_controller.dart';
import '../domain/playback_state.dart';
import 'player_controls.dart';
import 'queue_panel.dart';
import 'seek_bar.dart';
import 'volume_control.dart';

class PlayerBar extends ConsumerWidget {
  const PlayerBar({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = _NowPlayingInfo(compact: compact);

    if (compact) {
      return Material(
        color: MelodyColors.surfaceHigh,
        child: SizedBox(
          height: 66,
          child: Column(
            children: [
              const ThinProgress(),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: Spacing.md),
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => showQueueSheet(context),
                          child: info,
                        ),
                      ),
                      const TransportControls(compact: true),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Material(
      color: MelodyColors.surfaceHigh,
      child: SizedBox(
        height: 88,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
          child: Row(
            children: [
              Expanded(flex: 3, child: info),
              const Expanded(
                flex: 4,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [TransportControls(), SeekBar()],
                ),
              ),
              const Expanded(
                flex: 3,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [QueueToggleButton(), VolumeControl()],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NowPlayingInfo extends ConsumerWidget {
  const _NowPlayingInfo({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final song = ref.watch(playerControllerProvider.select((s) => s.current));
    final status = ref.watch(playerControllerProvider.select((s) => s.status));
    final error =
        ref.watch(playerControllerProvider.select((s) => s.errorMessage));

    final isError = status == PlaybackStatus.error;
    final subtitle = isError ? error : song?.artist;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Container(
          width: compact ? 40 : 48,
          height: compact ? 40 : 48,
          decoration: BoxDecoration(
            color: MelodyColors.outline,
            borderRadius: BorderRadius.circular(Spacing.sm),
          ),
          child: const Icon(
            Icons.music_note_rounded,
            color: MelodyColors.textSecondary,
          ),
        ),
        const SizedBox(width: Spacing.md),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                song?.title ?? 'Nothing playing',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: song == null
                    ? textTheme.bodyMedium
                        ?.copyWith(color: MelodyColors.textSecondary)
                    : textTheme.bodyMedium,
              ),
              if (subtitle != null)
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color:
                        isError ? MelodyColors.error : MelodyColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        if (song != null) FavoriteButton(songId: song.id),
      ],
    );
  }
}