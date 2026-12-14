import 'dart:io';
import 'dart:isolate';

import 'package:flutter_taglib/flutter_taglib.dart';

import '../domain/filename_parser.dart';
import '../domain/metadata_reader.dart';
import '../domain/scanned_track.dart';

class TagLibMetadataReader implements MetadataReader {
  const TagLibMetadataReader();

  @override
  Future<List<ScannedTrack>> readAll(List<String> paths) =>
      Isolate.run(() => _readAllSync(paths));
}

List<ScannedTrack> _readAllSync(List<String> paths) {
  final tracks = <ScannedTrack>[];
  for (final path in paths) {
    try {
      tracks.add(_readOne(path));
    } catch (_) {
      // Unreadable file: skip it rather than abort the whole scan.
    }
  }
  return tracks;
}

ScannedTrack _readOne(String path) {
  final stat = File(path).statSync();

  String? title, artist, album, genre;
  int? year, trackNumber;
  var durationMs = 0;
  var hasCover = false;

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
      hasCover = file.hasCover;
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
    hasCover: hasCover,
  );
}

String? _clean(String? value) {
  final v = value?.trim();
  return (v == null || v.isEmpty) ? null : v;
}