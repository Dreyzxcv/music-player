import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:melody/features/library/data/library_scanner.dart';
import 'package:melody/features/library/domain/metadata_reader.dart';
import 'package:melody/features/library/domain/scanned_track.dart';
import 'package:path/path.dart' as p;

class _FakeReader implements MetadataReader {
  @override
  Future<List<ScannedTrack>> readAll(List<String> paths) async => [
        for (final path in paths)
          ScannedTrack(
            path: path,
            title: p.basenameWithoutExtension(path),
            artist: unknownArtist,
            durationMs: 1000,
            fileSize: 0,
            modifiedAt: DateTime(2026),
          ),
      ];
}

void main() {
  late Directory root;

  setUp(() {
    root = Directory.systemTemp.createTempSync('melody_scan_');
    File(p.join(root.path, 'a.mp3')).createSync();
    File(p.join(root.path, 'b.FLAC')).createSync();
    File(p.join(root.path, 'notes.txt')).createSync();
    Directory(p.join(root.path, 'sub')).createSync();
    File(p.join(root.path, 'sub', 'c.ogg')).createSync();
    File(p.join(root.path, 'sub', 'd.opus')).createSync();
  });

  tearDown(() => root.deleteSync(recursive: true));

  test('finds supported audio files recursively, ignoring others', () async {
    final scanner = LibraryScanner(_FakeReader());
    final files = await scanner.findAudioFiles(root.path);

    expect(
      files.map(p.basename),
      unorderedEquals(['a.mp3', 'b.FLAC', 'c.ogg', 'd.opus']),
    );
  });

  test('scan returns one track per file, across chunks', () async {
    final scanner = LibraryScanner(_FakeReader(), chunkSize: 3);
    final tracks = await scanner.scan(root.path);
    expect(tracks, hasLength(4));
  });

  test('missing directory returns nothing', () async {
    final scanner = LibraryScanner(_FakeReader());
    final files = await scanner.findAudioFiles(p.join(root.path, 'nope'));
    expect(files, isEmpty);
  });
}