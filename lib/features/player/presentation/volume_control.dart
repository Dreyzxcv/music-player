import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../application/player_controller.dart';

class VolumeControl extends ConsumerWidget {
  const VolumeControl({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final volume = ref.watch(playerControllerProvider.select((s) => s.volume));
    final controller = ref.read(playerControllerProvider.notifier);

    final icon = volume == 0
        ? Icons.volume_off_rounded
        : volume < 0.5
            ? Icons.volume_down_rounded
            : Icons.volume_up_rounded;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: volume == 0 ? 'Unmute' : 'Mute',
          onPressed: () => controller.setVolume(volume == 0 ? 1.0 : 0.0),
          icon: Icon(icon),
        ),
        SizedBox(
          width: 110,
          child: Slider(value: volume, onChanged: controller.setVolume),
        ),
      ],
    );
  }
}