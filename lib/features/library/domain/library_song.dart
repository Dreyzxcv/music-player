class LibrarySong {
  const LibrarySong({
    required this.id,
    required this.title,
    required this.artist,
    required this.durationMs,
    required this.isMissing,
    this.album,
    this.filePath,
    this.artworkPath,
    this.genre,
    this.trackNumber,
    this.dateAdded,
    this.artistId,
    this.albumId,
  });

  final int id;
  final String title;
  final String artist;
  final String? album;
  final int durationMs;
  final String? filePath;
  final bool isMissing;
  final String? artworkPath;
  final String? genre;
  final int? trackNumber;
  final DateTime? dateAdded;
  final int? artistId;
  final int? albumId;
}
