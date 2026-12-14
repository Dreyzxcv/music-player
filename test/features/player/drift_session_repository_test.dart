import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody/data/database/app_database.dart';
import 'package:melody/features/library/data/drift_library_repository.dart';
import 'package:melody/features/library/domain/scanned_track.dart';
import 'package:melody/features/player/data/drift_session_repository.dart';
import 'package:melody/features/player/domain/repeat_mode.dart';
import 'package:path/path.dart' as p;

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('round-trips the shuffled queue and settings', () async {
    final library = DriftLibraryRepository(db);
    await library.importScan(
      directory: 'music',
      tracks: [
        for (final name in ['a', 'b'])
          ScannedTrack(
            path: p.join('music', '$name.mp3'),
            title: name,
            artist: 'Artist',
            durationMs: 1000,
            fileSize: 1,
            modifiedAt: DateTime(2026),
          ),
      ],
    );
    final songs = await library.watchSongs().first;
    final a = songs[0];
    final b = songs[1];
    final repo = DriftSessionRepository(db);

    await repo.saveQueue(
      queue: [b, a],
      originalQueue: [a, b],
      currentIndex: 1,
    );
    for (final seconds in [1, 9]) {
      await repo.saveSettings(
        position: Duration(seconds: seconds),
        shuffle: true,
        repeat: RepeatMode.all,
        volume: 0.5,
      );
    }
    final session = await repo.load();

    expect([for (final s in session.queue) s.id], [b.id, a.id]);
    expect([for (final s in session.originalQueue) s.id], [a.id, b.id]);
    expect(session.currentIndex, 1);
    expect(session.position, const Duration(seconds: 9));
    expect(session.shuffle, isTrue);
    expect(session.repeat, RepeatMode.all);
    expect(session.volume, 0.5);
  });
}
