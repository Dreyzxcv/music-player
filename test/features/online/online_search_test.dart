import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody/features/online/application/online_providers.dart';
import 'package:melody/features/online/domain/music_provider.dart';

class _FakeKeys implements ApiKeyStore {
  String? key;

  @override
  Future<String?> read() async => key;

  @override
  Future<void> write(String? value) async => key = value;
}

class _FakeProvider implements MusicProvider {
  int calls = 0;

  @override
  String get sourceName => 'Fake';

  @override
  Future<List<OnlineItem>> search(
    String query,
    OnlineKind kind, {
    required String apiKey,
  }) async {
    calls++;
    return [OnlineItem(id: '1', kind: kind, title: query)];
  }

  @override
  Uri linkFor(OnlineItem item) => Uri.parse('https://example.com');
}

void main() {
  late _FakeKeys keys;
  late _FakeProvider provider;
  late ProviderContainer container;

  setUp(() {
    keys = _FakeKeys();
    provider = _FakeProvider();
    container = ProviderContainer(
      overrides: [
        apiKeyStoreProvider.overrideWithValue(keys),
        musicProviderProvider.overrideWithValue(provider),
      ],
    );
  });
  tearDown(() => container.dispose());

  OnlineSearch search() => container.read(onlineSearchProvider.notifier);
  OnlineSearchState state() => container.read(onlineSearchProvider);

  test('asks for a key instead of calling the service', () async {
    await search().search('song');

    expect(state().error, contains('API key'));
    expect(provider.calls, 0);
  });

  test('repeating a search does not spend another request', () async {
    keys.key = 'k';

    await search().search('Song');
    await search().search('song ');

    expect(state().results, hasLength(1));
    expect(provider.calls, 1);
  });
}
