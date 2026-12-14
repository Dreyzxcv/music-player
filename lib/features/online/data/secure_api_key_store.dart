import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/music_provider.dart';

/// Keeps the API key in the OS credential store, never in the database.
class SecureApiKeyStore implements ApiKeyStore {
  const SecureApiKeyStore([this._storage = const FlutterSecureStorage()]);

  static const _name = 'youtube.apiKey';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() => _storage.read(key: _name);

  @override
  Future<void> write(String? key) async {
    final value = key?.trim();
    if (value == null || value.isEmpty) {
      await _storage.delete(key: _name);
    } else {
      await _storage.write(key: _name, value: value);
    }
  }
}
