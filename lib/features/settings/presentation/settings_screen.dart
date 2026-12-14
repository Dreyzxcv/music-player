import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/colors.dart';
import '../../../app/theme/spacing.dart';
import '../../library/application/library_providers.dart';
import '../../library/application/scan_controller.dart';
import '../../library/domain/music_folder.dart';
import '../../online/presentation/youtube_settings.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scan = ref.watch(scanControllerProvider);
    final text = Theme.of(context).textTheme;
    final folders =
        ref.watch(musicFoldersProvider).value ?? const <MusicFolder>[];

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
        // Android's picker returns temporary copies, so folders only there.
        if (!Platform.isAndroid)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: scan.isScanning
                  ? null
                  : () => ref.read(scanControllerProvider.notifier).addFiles(),
              icon: const Icon(Icons.audio_file_rounded),
              label: const Text('Add files'),
            ),
          ),
        for (final folder in folders)
          _FolderTile(folder: folder, busy: scan.isScanning),
        if (folders.length > 1)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: scan.isScanning
                  ? null
                  : () => ref
                      .read(scanControllerProvider.notifier)
                      .rescan([for (final f in folders) f.path]),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Rescan all'),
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
        const SizedBox(height: Spacing.xl),
        const YouTubeSettings(),
      ],
    );
  }
}

class _FolderTile extends ConsumerWidget {
  const _FolderTile({required this.folder, required this.busy});

  final MusicFolder folder;
  final bool busy;

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(scanControllerProvider.notifier);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove folder?'),
        content: Text(
          'Songs from "${folder.path}" will leave your library, playlists, '
          'liked songs, queue and history. Your files are not deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true) await controller.removeFolder(folder.path);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scanned = folder.lastScannedAt;
    final when = scanned == null
        ? 'never scanned'
        : 'scanned ${scanned.toString().substring(0, 16)}';

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.folder_rounded),
      title: Text(folder.path, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text('${folder.trackCount} files · $when'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Rescan folder',
            onPressed: busy
                ? null
                : () => ref
                    .read(scanControllerProvider.notifier)
                    .rescan([folder.path]),
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Remove folder',
            onPressed: busy ? null : () => _remove(context, ref),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
    );
  }
}
