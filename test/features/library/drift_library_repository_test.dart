import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody/data/database/app_database.dart';
import 'package:melody/features/library/data/drift_library_repository.dart';
import 'package:melody/features/library/domain/scanned_track.dart';
import 'package:path/path.dart' as p;

ScannedTrack track(
  String path, {
  String title = 'Song',
  String artist = 'Artist',
  String? album,
}) =>
    ScannedTrack(
      path: path,
      title: title,
      artist: artist,
      album: album,
      durationMs: 1000,
      fileSize: 1,
      modifiedAt: DateTime(2026),
    );

void main() {
  late AppDatabase db;
  late DriftLibraryRepository repo;
  final a = p.join('music', 'a.mp3');
  final b = p.join('music', 'b.mp3');

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftLibraryRepository(db);
  });
  tearDown(() => db.close());

  test('imports tracks with one shared artist and album', () async {
    final summary = await repo.importScan(
      directory: 'music',
      tracks: [track(a, album: 'Album'), track(b, album: 'Album')],
    );

    expect(summary.added, 2);
    expect(await repo.watchSongs().first, hasLength(2));
    expect(await db.select(db.artists).get(), hasLength(1));
    expect(await db.select(db.albums).get(), hasLength(1));
  });

  test('re-import updates in place and keeps date added', () async {
    await repo.importScan(directory: 'music', tracks: [track(a)]);
    final before = await db.select(db.songs).getSingle();

    final summary = await repo.importScan(
      directory: 'music',
      tracks: [track(a, title: 'Renamed')],
    );
    final after = await db.select(db.songs).getSingle();

    expect(summary.added, 0);
    expect(summary.updated, 1);
    expect(after.title, 'Renamed');
    expect(after.dateAdded, before.dateAdded);
  });

  test('artist names match ignoring case and spacing', () async {
    await repo.importScan(
      directory: 'music',
      tracks: [track(a, artist: 'Queen'), track(b, artist: '  queen ')],
    );
    expect(await db.select(db.artists).get(), hasLength(1));
  });

  test('removed files are flagged missing and restored on return', () async {
    await repo.importScan(directory: 'music', tracks: [track(a), track(b)]);

    final summary = await repo.importScan(directory: 'music', tracks: [track(a)]);
    expect(summary.missing, 1);
    final songs = await db.select(db.songs).get();
    expect(songs.where((s) => s.isMissing).single.filePath, b);

    await repo.importScan(directory: 'music', tracks: [track(a), track(b)]);
    expect((await db.select(db.songs).get()).any((s) => s.isMissing), isFalse);
  });

  test('songs outside the scanned folder are not flagged', () async {
    await repo.importScan(directory: 'music', tracks: [track(a)]);
    await repo.importScan(directory: 'other', tracks: []);
    expect((await db.select(db.songs).get()).single.isMissing, isFalse);
  });
}
