import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/colors.dart';
import '../../../app/theme/spacing.dart';
import '../../library/application/scan_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scan = ref.watch(scanControllerProvider);
    final text = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(Spacing.lg),
      children: [
        Text('Settings', style: text.headlineSmall),
        const SizedBox(height: Spacing.lg),
        Text('Music folders', style: text.titleMedium),
        const SizedBox(height: Spacing.sm),
        Text(
          'Pick a folder and MELODY will scan it for audio files.',
          style: text.bodyMedium?.copyWith(color: MelodyColors.textSecondary),
        ),
        const SizedBox(height: Spacing.md),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: scan.isScanning
                ? null
                : () => ref.read(scanControllerProvider.notifier).addFolder(),
            icon: scan.isScanning
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.create_new_folder_rounded),
            label: Text(scan.isScanning ? 'Scanning…' : 'Add music folder'),
          ),
        ),
        if (scan.message != null)
          Padding(
            padding: const EdgeInsets.only(top: Spacing.md),
            child: Text(
              scan.message!,
              style: text.bodyMedium?.copyWith(
                color: scan.isError
                    ? MelodyColors.error
                    : MelodyColors.textSecondary,
              ),
            ),
          ),
      ],
    );
  }
}