import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:melody/features/online/data/youtube_provider.dart';
import 'package:melody/features/online/domain/music_provider.dart';

const _body = '''
{"items": [
  {"id": {"videoId": "abc"},
   "snippet": {"title": "Rock &amp; Roll &#39;26", "channelTitle": "Band",
               "thumbnails": {"medium": {"url": "https://img/1.jpg"}}}},
  {"id": {}, "snippet": {"title": "No id"}}
]}
''';

Future<Object> failure(int status, String body) async {
  final provider = YouTubeProvider(
    get: (_, _) async => (status: status, body: body),
  );
  try {
    await provider.search('x', OnlineKind.song, apiKey: 'k');
  } catch (e) {
    return e;
  }
  return 'no error';
}

void main() {
  test('parses songs and keeps the key out of the URL', () async {
    late Uri url;
    late Map<String, String> headers;
    final provider = YouTubeProvider(
      get: (u, h) async {
        url = u;
        headers = h;
        return (status: 200, body: _body);
      },
    );

    final results =
        await provider.search('rock', OnlineKind.song, apiKey: 'secret');

    expect(results.single.title, "Rock & Roll '26");
    expect(results.single.subtitle, 'Band');
    expect(url.queryParameters['videoCategoryId'], '10');
    expect(url.toString(), isNot(contains('secret')));
    expect(headers['X-Goog-Api-Key'], 'secret');
    expect(
      provider.linkFor(results.single).toString(),
      'https://music.youtube.com/watch?v=abc',
    );
  });

  test('explains quota, key and network failures', () async {
    expect('${await failure(403, 'quotaExceeded')}', contains('limit'));
    expect('${await failure(400, 'API_KEY_INVALID')}', contains('API key'));

    final offline = YouTubeProvider(
      get: (_, _) async => throw const SocketException('down'),
    );
    await expectLater(
      offline.search('x', OnlineKind.song, apiKey: 'k'),
      throwsA(isA<OnlineException>()),
    );
  });
}
