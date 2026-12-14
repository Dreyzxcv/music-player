import 'playlist.dart';

abstract class PlaylistsRepository {
  Stream<List<PlaylistSummary>> watchPlaylists();
  Stream<List<PlaylistEntry>> watchEntries(int playlistId);

  Future<int> create(String name);
  Future<void> rename(int playlistId, String name);
  Future<void> delete(int playlistId);

  Future<void> addSong(int playlistId, int songId);
  Future<void> removeEntry(int entryId);
}
