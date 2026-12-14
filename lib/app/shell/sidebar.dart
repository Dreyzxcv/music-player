import 'package:material_ui/material_ui.dart';

import '../destinations.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';

class Sidebar extends StatelessWidget {
  const Sidebar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: MelodyColors.surface,
      child: SizedBox(
        width: 240,
        child: Padding(
          padding: const EdgeInsets.all(Spacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    Spacing.sm, Spacing.sm, Spacing.sm, Spacing.lg),
                child: Text(
                  'MELODY',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              for (var i = 0; i < melodyDestinations.length; i++)
                ListTile(
                  selected: i == selectedIndex,
                  leading: Icon(i == selectedIndex
                      ? melodyDestinations[i].selectedIcon
                      : melodyDestinations[i].icon),
                  title: Text(melodyDestinations[i].label),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(Spacing.radius)),
                  onTap: () => onSelected(i),
                ),
            ],
          ),
        ),
      ),
    );
  }
}