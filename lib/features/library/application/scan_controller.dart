import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/permissions.dart';
import '../../player/application/player_controller.dart';
import '../data/library_scanner.dart';
import '../data/taglib_metadata_reader.dart';
import 'library_providers.dart';

final libraryScannerProvider = Provider<LibraryScanner>(
  (ref) => LibraryScanner(const TagLibMetadataReader()),
);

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