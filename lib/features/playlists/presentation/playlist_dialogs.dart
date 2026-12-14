import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../library/domain/library_song.dart';
import '../application/playlists_providers.dart';

/// Returns the trimmed name, or null when cancelled.
Future<String?> askPlaylistName(
  BuildContext context, {
  String title = 'New playlist',
  String initial = '',
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _NameDialog(title: title, initial: initial),
  );
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title, required this.initial});

  final String title;
  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isNotEmpty) Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 80,
        decoration: const InputDecoration(labelText: 'Name'),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }
}

/// Returns the new text (may be empty to clear it), or null when cancelled.
Future<String?> askPlaylistDescription(
  BuildContext context, {
  String initial = '',
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _DescriptionDialog(initial: initial),
  );
}

class _DescriptionDialog extends StatefulWidget {
  const _DescriptionDialog({required this.initial});

  final String initial;

  @override
  State<_DescriptionDialog> createState() => _DescriptionDialogState();
}

class _DescriptionDialogState extends State<_DescriptionDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit description'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 300,
        maxLines: 3,
        decoration: const InputDecoration(labelText: 'Description'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

/// Marks the "New playlist" choice; real ids start at 1.
const _createNew = -1;

Future<void> showAddToPlaylist(
  BuildContext context,
  WidgetRef ref,
  LibrarySong song,
) async {
  final repo = ref.read(playlistsRepositoryProvider);
  final messenger = ScaffoldMessenger.of(context);

  var id = await showDialog<int>(
    context: context,
    builder: (_) => const _PickerDialog(),
  );
  if (id == null) return;

  try {
    if (id == _createNew) {
      if (!context.mounted) return;
      final name = await askPlaylistName(context);
      if (name == null) return;
      id = await repo.create(name);
    }
    await repo.addSong(id, song.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Added to playlist')));
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Could not add to the playlist.')),
    );
  }
}

class _PickerDialog extends ConsumerWidget {
  const _PickerDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlists = ref.watch(playlistsProvider).value ?? const [];

    return SimpleDialog(
      title: const Text('Add to playlist'),
      children: [
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, _createNew),
          child: const Text('New playlist…'),
        ),
        for (final p in playlists)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, p.id),
            child: Text(p.name),
          ),
      ],
    );
  }
}
