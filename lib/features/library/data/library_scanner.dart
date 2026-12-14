import 'dart:io';

import '../domain/audio_formats.dart';
import '../domain/metadata_reader.dart';
import '../domain/scanned_track.dart';

class LibraryScanner {
  LibraryScanner(this._reader, {this.chunkSize = 100});

  final MetadataReader _reader;
  final int chunkSize;

  Future<List<String>> findAudioFiles(String directory) async {
    final dir = Directory(directory);
    if (!await dir.exists()) return const [];

    final found = <String>[];
    final entries = dir
        .list(recursive: true, followLinks: false)
        .handleError((Object _) {}, test: (e) => e is FileSystemException);

    await for (final entity in entries) {
      if (entity is File && isSupportedAudioFile(entity.path)) {
        found.add(entity.path);
      }
    }
    return found;
  }

  Future<List<ScannedTrack>> scan(String directory) async =>
      readFiles(await findAudioFiles(directory));

  /// Reads metadata for [paths], skipping unsupported extensions.
  Future<List<ScannedTrack>> readFiles(List<String> files) async {
    final paths = files.where(isSupportedAudioFile).toList();
    final tracks = <ScannedTrack>[];

    for (var i = 0; i < paths.length; i += chunkSize) {
      final end = i + chunkSize < paths.length ? i + chunkSize : paths.length;
      tracks.addAll(await _reader.readAll(paths.sublist(i, end)));
    }
    return tracks;
  }
}