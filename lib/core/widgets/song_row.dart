import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';
import '../../app/theme/spacing.dart';
import '../utils/format.dart';

class SongRow extends StatelessWidget {
  const SongRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.durationMs,
    this.isMissing = false,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final int durationMs;
  final bool isMissing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      enabled: !isMissing,
      onTap: onTap,
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: MelodyColors.outline,
          borderRadius: BorderRadius.circular(Spacing.sm),
        ),
        child: const Icon(Icons.music_note_rounded,
            color: MelodyColors.textSecondary),
      ),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        isMissing ? '$subtitle · file missing' : subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(
        formatDuration(durationMs),
        style: Theme.of(context)
            .textTheme
            .bodySmall
            ?.copyWith(color: MelodyColors.textSecondary),
      ),
    );
  }
}