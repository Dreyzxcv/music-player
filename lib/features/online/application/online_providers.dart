import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/secure_api_key_store.dart';
import '../data/youtube_provider.dart';
import '../domain/music_provider.dart';

final musicProviderProvider = Provider<MusicProvider>(
  (ref) => YouTubeProvider(),
);

final apiKeyStoreProvider = Provider<ApiKeyStore>(
  (ref) => const SecureApiKeyStore(),
);

final apiKeyProvider = FutureProvider<String?>(
  (ref) => ref.watch(apiKeyStoreProvider).read(),
);

/// Opens a link outside the app. Returns false when nothing could open it.
final linkOpenerProvider = Provider<Future<bool> Function(Uri)>(
  (ref) => (url) => launchUrl(url, mode: LaunchMode.externalApplication),
);

class OnlineSearchState {
  const OnlineSearchState({
    this.query = '',
    this.kind = OnlineKind.song,
    this.isLoading = false,
    this.results,
    this.error,
  });

  final String query;
  final OnlineKind kind;
  final bool isLoading;

  /// Null until a search has finished.
  final List<OnlineItem>? results;
  final String? error;
}

/// Searches only when asked: each request uses up the small daily limit.
class OnlineSearch extends Notifier<OnlineSearchState> {
  /// Held in memory only, so nothing from YouTube outlives the session.
  final _cache = <(OnlineKind, String), List<OnlineItem>>{};
  int _token = 0;

  @override
  OnlineSearchState build() => const OnlineSearchState();

  Future<void> search(String query, {OnlineKind? kind}) async {
    final text = query.trim();
    final wanted = kind ?? state.kind;
    final token = ++_token;
    if (text.isEmpty) {
      state = OnlineSearchState(kind: wanted);
      return;
    }

    final cacheKey = (wanted, text.toLowerCase());
    final cached = _cache[cacheKey];
    if (cached != null) {
      state = OnlineSearchState(query: text, kind: wanted, results: cached);
      return;
    }

    state = OnlineSearchState(query: text, kind: wanted, isLoading: true);
    try {
      final key = await ref.read(apiKeyStoreProvider).read();
      if (key == null || key.isEmpty) {
        throw const OnlineException('Add your YouTube API key in Settings.');
      }
      final results = await ref
          .read(musicProviderProvider)
          .search(text, wanted, apiKey: key);
      if (token != _token) return;
      _cache[cacheKey] = results;
      state = OnlineSearchState(query: text, kind: wanted, results: results);
    } catch (e) {
      if (token != _token) return;
      state = OnlineSearchState(
        query: text,
        kind: wanted,
        error: e is OnlineException ? e.message : 'Search failed: $e',
      );
    }
  }
}

final onlineSearchProvider =
    NotifierProvider<OnlineSearch, OnlineSearchState>(OnlineSearch.new);
