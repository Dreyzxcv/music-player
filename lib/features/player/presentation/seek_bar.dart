import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/colors.dart';
import '../../../core/utils/format.dart';
import '../application/player_controller.dart';
import '../application/player_providers.dart';

/// Seek slider with elapsed and total time. Only this widget watches the
/// fast-changing position stream.
class SeekBar extends ConsumerStatefulWidget {
  const SeekBar({super.key});

  @override
  ConsumerState<SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends ConsumerState<SeekBar> {
  /// Slider value while the user is dragging, so the thumb ignores the
  /// position stream until they let go.
  double? _dragMs;

  @override
  Widget build(BuildContext context) {
    final duration =
        ref.watch(playerControllerProvider.select((s) => s.duration));
    final hasTrack =
        ref.watch(playerControllerProvider.select((s) => s.current != null));
    final position = ref.watch(positionProvider).value ?? Duration.zero;

    final maxMs = duration.inMilliseconds.toDouble();
    final seekable = hasTrack && maxMs > 0;
    final upper = seekable ? maxMs : 1.0;
    final shownMs =
        (_dragMs ?? position.inMilliseconds.toDouble()).clamp(0.0, upper).toDouble();

    final timeStyle = Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(color: MelodyColors.textSecondary);

    return Row(
      children: [
        SizedBox(
          width: 44,
          child: Text(
            formatDuration(shownMs.round()),
            textAlign: TextAlign.right,
            style: timeStyle,
          ),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
            ),
            child: Slider(
              value: shownMs,
              max: upper,
              onChanged: seekable ? (v) => setState(() => _dragMs = v) : null,
              onChangeEnd: (v) {
                ref
                    .read(playerControllerProvider.notifier)
                    .seek(Duration(milliseconds: v.round()));
                setState(() => _dragMs = null);
              },
            ),
          ),
        ),
        SizedBox(
          width: 44,
          child: Text(formatDuration(duration.inMilliseconds), style: timeStyle),
        ),
      ],
    );
  }
}

/// Thin progress line for the compact (mobile) mini-player.
class ThinProgress extends ConsumerWidget {
  const ThinProgress({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final duration =
        ref.watch(playerControllerProvider.select((s) => s.duration));
    final position = ref.watch(positionProvider).value ?? Duration.zero;
    final total = duration.inMilliseconds;
    final value =
        total > 0 ? (position.inMilliseconds / total).clamp(0.0, 1.0) : 0.0;

    return LinearProgressIndicator(
      value: value.toDouble(),
      minHeight: 2,
      backgroundColor: MelodyColors.outline,
    );
  }
}