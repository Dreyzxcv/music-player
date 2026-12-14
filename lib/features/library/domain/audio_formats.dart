import 'package:path/path.dart' as p;

const supportedAudioExtensions = {
  '.mp3',
  '.flac',
  '.m4a',
  '.aac',
  '.ogg',
  '.opus',
  '.wav',
};

bool isSupportedAudioFile(String path) =>
    supportedAudioExtensions.contains(p.extension(path).toLowerCase());