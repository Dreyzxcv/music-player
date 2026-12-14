const unknownArtist = 'Unknown Artist';

/// Plain data only, so it can cross isolate boundaries.
class ScannedTrack {
  const ScannedTrack({
    required this.path,
    required this.title,
    required this.artist,
    required this.durationMs,
    required this.fileSize,
    required this.modifiedAt,
    this.album,
    this.genre,
    this.year,
    this.trackNumber,
    this.artworkPath,
  });

  final String path;
  final String title;
  final String artist;
  final String? album;
  final String? genre;
  final int? year;
  final int? trackNumber;
  final int durationMs;
  final int fileSize;
  final DateTime modifiedAt;

  /// Cached copy of the embedded cover image, if the file has one.
  final String? artworkPath;
}