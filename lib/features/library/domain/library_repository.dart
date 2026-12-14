import 'library_song.dart';
import 'music_folder.dart';
import 'scanned_track.dart';

class ImportSummary {
  const ImportSummary({
    required this.added,
    required this.updated,
    required this.missing,
  });

  final int added;
  final int updated;
  final int missing;
}

abstract interface class LibraryRepository {
  Future<ImportSummary> importScan({
    required String directory,
    required List<ScannedTrack> tracks,
  });

  Stream<List<LibrarySong>> watchSongs();

  Stream<List<MusicFolder>> watchFolders();

  /// Forgets a folder and its songs. Files on disk are not touched.
  /// Returns the ids of the songs that were removed.
  Future<Set<int>> removeFolder(String path);
}

String normalizeName(String value) =>
    value.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
