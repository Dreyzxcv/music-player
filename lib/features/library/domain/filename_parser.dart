import 'package:path/path.dart' as p;

final _leadingTrackNumber = RegExp(r'^\d{1,3}\s*[-._)]\s*');

/// "01 - Song.mp3" -> title "Song". "Artist - Song.mp3" -> both.
({String title, String? artist}) parseFileName(String path) {
  final base = p.basenameWithoutExtension(path).trim();
  final name = base.replaceFirst(_leadingTrackNumber, '').trim();

  final split = name.indexOf(' - ');
  if (split > 0) {
    final artist = name.substring(0, split).trim();
    final title = name.substring(split + 3).trim();
    if (artist.isNotEmpty && title.isNotEmpty) {
      return (title: title, artist: artist);
    }
  }
  return (title: name.isEmpty ? base : name, artist: null);
}