import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/music_provider.dart';

typedef HttpReply = ({int status, String body});
typedef HttpGet = Future<HttpReply> Function(
  Uri url,
  Map<String, String> headers,
);

/// YouTube search through the official Data API. Playback is handed off to
/// YouTube Music; MELODY never touches the audio.
class YouTubeProvider implements MusicProvider {
  YouTubeProvider({HttpGet? get}) : _get = get ?? _httpGet;

  final HttpGet _get;

  @override
  String get sourceName => 'YouTube';

  @override
  Future<List<OnlineItem>> search(
    String query,
    OnlineKind kind, {
    required String apiKey,
  }) async {
    final url = Uri.https('www.googleapis.com', '/youtube/v3/search', {
      'part': 'snippet',
      'q': query,
      'maxResults': '20',
      'type': switch (kind) {
        OnlineKind.song => 'video',
        OnlineKind.artist => 'channel',
        OnlineKind.playlist => 'playlist',
      },
      // Category 10 is Music. The API only accepts it for videos.
      if (kind == OnlineKind.song) 'videoCategoryId': '10',
    });

    final HttpReply reply;
    try {
      // A header keeps the key out of URLs, which tend to end up in logs.
      reply = await _get(url, {'X-Goog-Api-Key': apiKey});
    } on TimeoutException {
      throw const OnlineException('YouTube took too long to answer.');
    } on IOException {
      throw const OnlineException(
        'Could not reach YouTube. Check your internet connection.',
      );
    }

    if (reply.status != 200) throw _errorFor(reply);

    try {
      final json = jsonDecode(reply.body) as Map<String, dynamic>;
      return [
        for (final item in json['items'] as List<dynamic>)
          ?_parse(item as Map<String, dynamic>, kind),
      ];
    } catch (_) {
      throw const OnlineException('YouTube sent an unreadable answer.');
    }
  }

  @override
  Uri linkFor(OnlineItem item) => switch (item.kind) {
        OnlineKind.song =>
          Uri.https('music.youtube.com', '/watch', {'v': item.id}),
        OnlineKind.artist =>
          Uri.https('music.youtube.com', '/channel/${item.id}'),
        OnlineKind.playlist =>
          Uri.https('music.youtube.com', '/playlist', {'list': item.id}),
      };

  OnlineItem? _parse(Map<String, dynamic> item, OnlineKind kind) {
    final ids = item['id'] as Map<String, dynamic>?;
    final snippet = item['snippet'] as Map<String, dynamic>?;
    final id = ids?[switch (kind) {
      OnlineKind.song => 'videoId',
      OnlineKind.artist => 'channelId',
      OnlineKind.playlist => 'playlistId',
    }] as String?;
    final title = snippet?['title'] as String?;
    if (id == null || title == null) return null;

    final thumbnails = snippet!['thumbnails'] as Map<String, dynamic>?;
    final thumbnail = (thumbnails?['medium'] ?? thumbnails?['default'])
        as Map<String, dynamic>?;
    final channel = snippet['channelTitle'] as String?;

    return OnlineItem(
      id: id,
      kind: kind,
      title: decodeHtml(title),
      subtitle: kind == OnlineKind.artist || channel == null
          ? null
          : decodeHtml(channel),
      thumbnailUrl: thumbnail?['url'] as String?,
    );
  }

  OnlineException _errorFor(HttpReply reply) {
    final body = reply.body.toLowerCase();
    if (reply.status == 429 ||
        body.contains('quotaexceeded') ||
        body.contains('ratelimitexceeded')) {
      return const OnlineException(
        'Daily YouTube search limit reached. It resets at midnight Pacific '
        'Time.',
      );
    }
    if (body.contains('api_key_invalid') || body.contains('api key not valid')) {
      return const OnlineException(
        'YouTube rejected the API key. Check it in Settings.',
      );
    }
    if (reply.status == 403) {
      return const OnlineException(
        'Access denied. Make sure "YouTube Data API v3" is enabled for your '
        'key.',
      );
    }
    return OnlineException('YouTube search failed (${reply.status}).');
  }
}

/// The API returns titles with HTML entities such as `&amp;` and `&#39;`.
String decodeHtml(String text) => text.replaceAllMapped(
      RegExp(r'&(#x[0-9a-fA-F]+|#\d+|amp|lt|gt|quot|apos);'),
      (m) {
        final entity = m[1]!;
        const named = {
          'amp': '&',
          'lt': '<',
          'gt': '>',
          'quot': '"',
          'apos': "'",
        };
        final known = named[entity];
        if (known != null) return known;
        final code = entity.startsWith('#x')
            ? int.tryParse(entity.substring(2), radix: 16)
            : int.tryParse(entity.substring(1));
        return code == null || code > 0x10FFFF
            ? m[0]!
            : String.fromCharCode(code);
      },
    );

Future<HttpReply> _httpGet(Uri url, Map<String, String> headers) async {
  const limit = Duration(seconds: 15);
  final client = HttpClient()..connectionTimeout = limit;
  try {
    final request = await client.getUrl(url).timeout(limit);
    headers.forEach(request.headers.set);
    final response = await request.close().timeout(limit);
    final body = await response.transform(utf8.decoder).join().timeout(limit);
    return (status: response.statusCode, body: body);
  } finally {
    client.close(force: true);
  }
}
