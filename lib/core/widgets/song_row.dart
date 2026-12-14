import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';
import '../utils/format.dart';
import 'artwork.dart';

class SongRow extends StatelessWidget {
  const SongRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.durationMs,
    this.isMissing = false,
    this.isCurrent = false,
    this.onTap,
    this.action,
    this.artworkPath,
  });

  final String title;
  final String subtitle;
  final int durationMs;
  final bool isMissing;

  /// True for the song that is currently loaded in the player.
  final bool isCurrent;
  final VoidCallback? onTap;

  /// Optional widget shown after the duration (menu or remove button).
  final Widget? action;
  final String? artworkPath;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return ListTile(
      enabled: !isMissing,
      onTap: onTap,
      leading: Artwork(
        path: artworkPath,
        size: 44,
        icon:
            isCurrent ? Icons.graphic_eq_rounded : Icons.music_note_rounded,
        iconColor: isCurrent ? accent : MelodyColors.textSecondary,
      ),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: isCurrent ? TextStyle(color: accent) : null,
      ),
      subtitle: Text(
        isMissing ? '$subtitle · file missing' : subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            formatDuration(durationMs),
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: MelodyColors.textSecondary),
          ),
          ?action,
        ],
      ),
    );
  }
}