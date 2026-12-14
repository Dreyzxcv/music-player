import 'package:material_ui/material_ui.dart';

import '../../../app/theme/colors.dart';
import '../../../app/theme/spacing.dart';

class PlayerBar extends StatelessWidget {
  const PlayerBar({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: MelodyColors.surfaceHigh,
      child: SizedBox(
        height: compact ? 64 : 88,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: MelodyColors.outline,
                  borderRadius: BorderRadius.circular(Spacing.sm),
                ),
                child: const Icon(Icons.music_note_rounded,
                    color: MelodyColors.textSecondary),
              ),
              const SizedBox(width: Spacing.md),
              Expanded(
                child: Text(
                  'Nothing playing',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: MelodyColors.textSecondary),
                ),
              ),
              if (!compact)
                const IconButton(
                    onPressed: null, icon: Icon(Icons.skip_previous_rounded)),
              const IconButton(
                  onPressed: null, icon: Icon(Icons.play_arrow_rounded)),
              if (!compact)
                const IconButton(
                    onPressed: null, icon: Icon(Icons.skip_next_rounded)),
            ],
          ),
        ),
      ),
    );
  }
}