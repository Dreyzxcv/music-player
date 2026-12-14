class LibrarySong {
  const LibrarySong({
    required this.id,
    required this.title,
    required this.artist,
    required this.durationMs,
    required this.isMissing,
    this.album,
    this.filePath,
  });

  final int id;
  final String title;
  final String artist;
  final String? album;
  final int durationMs;
  final String? filePath;
  final bool isMissing;
}
