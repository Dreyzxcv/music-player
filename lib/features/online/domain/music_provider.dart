enum OnlineKind {
  song('Songs'),
  artist('Artists'),
  playlist('Playlists');

  const OnlineKind(this.label);
  final String label;
}

/// A result from an online source. Only a reference: nothing is downloaded.
class OnlineItem {
  const OnlineItem({
    required this.id,
    required this.kind,
    required this.title,
    this.subtitle,
    this.thumbnailUrl,
  });

  final String id;
  final OnlineKind kind;
  final String title;

  /// Channel name, when it adds something to the title.
  final String? subtitle;
  final String? thumbnailUrl;
}

/// A failure with a message that can be shown to the user.
class OnlineException implements Exception {
  const OnlineException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// An online music source. Swap the implementation to change sources.
abstract interface class MusicProvider {
  /// Shown as the source label on results.
  String get sourceName;

  /// Throws [OnlineException].
  Future<List<OnlineItem>> search(
    String query,
    OnlineKind kind, {
    required String apiKey,
  });

  /// Where [item] opens for playback or viewing.
  Uri linkFor(OnlineItem item);
}

abstract interface class ApiKeyStore {
  Future<String?> read();

  /// A null or blank key removes it.
  Future<void> write(String? key);
}
