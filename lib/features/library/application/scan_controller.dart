import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../../../core/services/permissions.dart';
import '../../player/application/player_controller.dart';
import '../data/library_scanner.dart';
import '../data/taglib_metadata_reader.dart';
import '../domain/audio_formats.dart';
import 'library_providers.dart';

final libraryScannerProvider = Provider<LibraryScanner>(
  (ref) => LibraryScanner(
    const TagLibMetadataReader(artworkDirectory: _artworkDirectory),
  ),
);

Future<String> _artworkDirectory() async =>
    path.join((await getApplicationSupportDirectory()).path, 'artwork');

class ScanState {
  const ScanState({this.isScanning = false, this.message, this.isError = false});

  final bool isScanning;
  final String? message;
  final bool isError;
}

class ScanController extends Notifier<ScanState> {
  @override
  ScanState build() => const ScanState();

  Future<void> addFolder() async {
    if (state.isScanning) return;
    // ignore: deprecated_member_use
    final dir = await FilePicker.getDirectoryPath();
    if (dir == null) return;

    await _scan([dir], isRescan: false);
  }

  /// Imports individually picked files. Desktop only: Android's picker hands
  /// out temporary copies that would later go missing.
  Future<void> addFiles() async {
    if (state.isScanning) return;
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: [
        for (final e in supportedAudioExtensions) e.substring(1),
      ],
    );
    final files = [for (final f in picked) ?f.path];
    if (files.isEmpty) return;

    state = const ScanState(isScanning: true, message: 'Importing…');
    try {
      final tracks = await ref.read(libraryScannerProvider).readFiles(files);
      final s =
          await ref.read(libraryRepositoryProvider).importFiles(tracks);
      final skipped = files.length - tracks.length;
      state = ScanState(
        message: '${s.added} added, ${s.updated} updated, $skipped skipped',
        isError: tracks.isEmpty,
      );
    } catch (e) {
      state = ScanState(message: 'Import failed: $e', isError: true);
    }
  }

  Future<void> rescan(List<String> folders) async {
    if (state.isScanning || folders.isEmpty) return;
    await _scan(folders, isRescan: true);
  }

  Future<void> removeFolder(String path) async {
    if (state.isScanning) return;
    state = const ScanState(isScanning: true, message: 'Removing folder…');
    try {
      final removed =
          await ref.read(libraryRepositoryProvider).removeFolder(path);
      await ref.read(playerControllerProvider.notifier).removeSongs(removed);
      state = ScanState(
        message: 'Removed $path (${removed.length} songs). '
            'Your files were not deleted.',
      );
    } catch (e) {
      state = ScanState(message: 'Could not remove the folder: $e', isError: true);
    }
  }

  Future<void> _scan(List<String> folders, {required bool isRescan}) async {
    state = const ScanState(isScanning: true, message: 'Scanning…');
    try {
      if (!await ensureAudioPermission()) {
        state = const ScanState(
          message: 'Audio permission was denied.',
          isError: true,
        );
        return;
      }

      var added = 0;
      var updated = 0;
      var missing = 0;
      final unavailable = <String>[];

      for (final dir in folders) {
        // An unplugged drive must not mark the whole folder as missing.
        if (!await Directory(dir).exists()) {
          unavailable.add(dir);
          continue;
        }
        final tracks = await ref.read(libraryScannerProvider).scan(dir);
        if (tracks.isEmpty && !isRescan) {
          state = ScanState(message: 'No audio files found in $dir');
          return;
        }
        final s = await ref
            .read(libraryRepositoryProvider)
            .importScan(directory: dir, tracks: tracks);
        added += s.added;
        updated += s.updated;
        missing += s.missing;
      }

      if (isRescan) {
        missing +=
            await ref.read(libraryRepositoryProvider).refreshLooseFiles();
      }

      final summary = '$added added, $updated updated, $missing missing';
      state = unavailable.isEmpty
          ? ScanState(message: 'Scan complete: $summary')
          : ScanState(
              message: '$summary. Folder not found: ${unavailable.join(', ')}',
              isError: true,
            );
    } catch (e) {
      state = ScanState(message: 'Scan failed: $e', isError: true);
    }
  }
}

final scanControllerProvider =
    NotifierProvider<ScanController, ScanState>(ScanController.new);