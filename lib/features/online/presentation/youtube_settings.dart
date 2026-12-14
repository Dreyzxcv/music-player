import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/colors.dart';
import '../../../app/theme/spacing.dart';
import '../application/online_providers.dart';

class YouTubeSettings extends ConsumerStatefulWidget {
  const YouTubeSettings({super.key});

  @override
  ConsumerState<YouTubeSettings> createState() => _YouTubeSettingsState();
}

class _YouTubeSettingsState extends ConsumerState<YouTubeSettings> {
  final _key = TextEditingController();

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _save(String? value) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(apiKeyStoreProvider).write(value);
      if (!mounted) return;
      _key.clear();
      ref.invalidate(apiKeyProvider);
      messenger.showSnackBar(
        SnackBar(
          content: Text(value == null ? 'API key removed' : 'API key saved'),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not access secure storage.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(apiKeyProvider).value;
    final hasKey = saved != null && saved.isNotEmpty;
    final text = Theme.of(context).textTheme;
    final muted =
        text.bodyMedium?.copyWith(color: MelodyColors.textSecondary);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('YouTube', style: text.titleMedium),
        const SizedBox(height: Spacing.sm),
        Text(
          hasKey
              ? 'An API key is saved on this device.'
              : 'Add a YouTube Data API key to search YouTube.',
          style: muted,
        ),
        const SizedBox(height: Spacing.md),
        TextField(
          controller: _key,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: const InputDecoration(labelText: 'API key'),
        ),
        const SizedBox(height: Spacing.sm),
        Wrap(
          spacing: Spacing.sm,
          children: [
            FilledButton(
              onPressed: () {
                final value = _key.text.trim();
                if (value.isNotEmpty) _save(value);
              },
              child: const Text('Save key'),
            ),
            if (hasKey)
              TextButton(
                onPressed: () => _save(null),
                child: const Text('Remove key'),
              ),
          ],
        ),
        const SizedBox(height: Spacing.md),
        // YouTube requires API apps to link these.
        SelectableText(
          'YouTube search uses YouTube API Services. By using it you agree to '
          'the YouTube Terms of Service: https://www.youtube.com/t/terms\n'
          'Google Privacy Policy: https://policies.google.com/privacy',
          style: text.bodySmall?.copyWith(color: MelodyColors.textSecondary),
        ),
      ],
    );
  }
}
