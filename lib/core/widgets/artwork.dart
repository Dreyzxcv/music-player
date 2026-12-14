import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';
import '../../app/theme/spacing.dart';

/// Rounded cover image, with an icon when there is none or it cannot be read.
class Artwork extends StatelessWidget {
  const Artwork({
    super.key,
    required this.path,
    required this.size,
    this.icon = Icons.music_note_rounded,
    this.iconColor = MelodyColors.textSecondary,
  });

  final String? path;
  final double size;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final placeholder = Icon(icon, color: iconColor, size: size * 0.5);
    final file = path;

    return ClipRRect(
      borderRadius: BorderRadius.circular(Spacing.sm),
      child: Container(
        width: size,
        height: size,
        color: MelodyColors.outline,
        child: file == null
            ? placeholder
            : Image.file(
                File(file),
                fit: BoxFit.cover,
                // Decode at display size, not at the cover's full size.
                cacheWidth:
                    (size * MediaQuery.devicePixelRatioOf(context)).round(),
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}
