import 'scanned_track.dart';

abstract interface class MetadataReader {
  Future<List<ScannedTrack>> readAll(List<String> paths);
}