import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/permissions.dart';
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

    state = const ScanState(isScanning: true, message: 'Scanning…');
    try {
      if (!await ensureAudioPermission()) {
        state = const ScanState(
          message: 'Audio permission was denied.',
          isError: true,
        );
        return;
      }

      final tracks = await ref.read(libraryScannerProvider).scan(dir);
      if (tracks.isEmpty) {
        state = ScanState(message: 'No audio files found in $dir');
        return;
      }

      final s = await ref
          .read(libraryRepositoryProvider)
          .importScan(directory: dir, tracks: tracks);
      state = ScanState(
        message: 'Scanned $dir: ${s.added} added, ${s.updated} updated, '
            '${s.missing} missing',
      );
    } catch (e) {
      state = ScanState(message: 'Scan failed: $e', isError: true);
    }
  }
}

final scanControllerProvider =
    NotifierProvider<ScanController, ScanState>(ScanController.new);