import 'playlist.dart';

abstract class PlaylistsRepository {
  Stream<List<PlaylistSummary>> watchPlaylists();
  Stream<List<PlaylistEntry>> watchEntries(int playlistId);

  Future<int> create(String name);
  Future<void> rename(int playlistId, String name);
  Future<void> delete(int playlistId);

  /// A blank description clears it.
  Future<void> setDescription(int playlistId, String description);

  /// Copies the playlist and its songs. Returns the new id.
  Future<int> duplicate(int playlistId);

  Future<void> addSong(int playlistId, int songId);
  Future<void> removeEntry(int entryId);

  /// [to] is the final index after the move.
  Future<void> moveEntry(int playlistId, int from, int to);
}
