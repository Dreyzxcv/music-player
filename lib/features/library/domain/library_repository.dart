import 'library_song.dart';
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
}

String normalizeName(String value) =>
    value.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
