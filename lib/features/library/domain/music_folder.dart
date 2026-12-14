class MusicFolder {
  const MusicFolder({
    required this.path,
    required this.trackCount,
    this.lastScannedAt,
  });

  final String path;
  final int trackCount;
  final DateTime? lastScannedAt;
}
