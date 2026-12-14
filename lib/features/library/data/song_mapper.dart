import '../../../data/database/app_database.dart';
import '../domain/library_song.dart';

/// The one place a joined database row becomes a [LibrarySong].
LibrarySong librarySongFromRow(Song song, Artist artist, Album? album) =>
    LibrarySong(
      id: song.id,
      title: song.title,
      artist: artist.name,
      album: album?.title,
      durationMs: song.durationMs,
      filePath: song.filePath,
      isMissing: song.isMissing,
      artworkPath: song.artworkRef,
      genre: song.genre,
      trackNumber: song.trackNumber,
      dateAdded: song.dateAdded,
      artistId: song.artistId,
      albumId: song.albumId,
    );
