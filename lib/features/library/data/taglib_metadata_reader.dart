import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_taglib/flutter_taglib.dart';
import 'package:path/path.dart' as p;

import '../domain/filename_parser.dart';
import '../domain/metadata_reader.dart';
import '../domain/scanned_track.dart';

class TagLibMetadataReader implements MetadataReader {
  const TagLibMetadataReader({this.artworkDirectory});

  /// Where cover images are cached. Without it covers are skipped.
  final Future<String> Function()? artworkDirectory;

  @override
  Future<List<ScannedTrack>> readAll(List<String> paths) async {
    final artworkDir = await artworkDirectory?.call();
    return _readInIsolate(paths, artworkDir);
  }
}

// Top level so the isolate closure captures only sendable values.
Future<List<ScannedTrack>> _readInIsolate(
  List<String> paths,
  String? artworkDir,
) =>
    Isolate.run(() => _readAllSync(paths, artworkDir));

List<ScannedTrack> _readAllSync(List<String> paths, String? artworkDir) {
  final tracks = <ScannedTrack>[];
  for (final path in paths) {
    try {
      tracks.add(_readOne(path, artworkDir));
    } catch (_) {
      // Unreadable file: skip it rather than abort the whole scan.
    }
  }
  return tracks;
}

/// Songs of one album usually embed the same image, so it is stored once,
/// named by a hash of its bytes.
String? _cacheCover(Uint8List? bytes, String? directory) {
  if (bytes == null || bytes.isEmpty || directory == null) return null;
  try {
    var hash = 0xcbf29ce484222325;
    for (final byte in bytes) {
      hash = (hash ^ byte) * 0x100000001b3;
    }
    final name = '${hash.toUnsigned(63).toRadixString(16)}_${bytes.length}';
    final file = File(p.join(directory, name));
    if (!file.existsSync()) {
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync(bytes);
    }
    return file.path;
  } catch (_) {
    return null; // A missing cover must not lose the song.
  }
}

ScannedTrack _readOne(String path, String? artworkDir) {
  final stat = File(path).statSync();

  String? title, artist, album, genre;
  int? year, trackNumber;
  var durationMs = 0;
  String? artworkPath;

  TagLibFile? file;
  try {
    file = TagLibFile.open(path);
  } catch (_) {
    file = null; // corrupt or unsupported: use filename fallback below
  }

  if (file != null) {
    try {
      final y = file.year;
      final tn = file.track;

      title = _clean(file.title);
      artist = _clean(file.artist);
      album = _clean(file.album);
      genre = _clean(file.genre);
      year = y > 0 ? y : null;
      trackNumber = tn > 0 ? tn : null;
      durationMs = file.duration.inMilliseconds;
      if (file.hasCover) {
        artworkPath = _cacheCover(file.coverData, artworkDir);
      }
    } finally {
      file.close();
    }
  }

  final parsed = parseFileName(path);
  return ScannedTrack(
    path: path,
    title: title ?? parsed.title,
    artist: artist ?? parsed.artist ?? unknownArtist,
    album: album,
    genre: genre,
    year: year,
    trackNumber: trackNumber,
    durationMs: durationMs,
    fileSize: stat.size,
    modifiedAt: stat.modified,
    artworkPath: artworkPath,
  );
}

String? _clean(String? value) {
  final v = value?.trim();
  return (v == null || v.isEmpty) ? null : v;
}