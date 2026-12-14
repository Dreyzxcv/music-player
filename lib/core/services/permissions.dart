import 'dart:io';

import 'package:permission_handler/permission_handler.dart';

/// Desktop needs nothing. Android 13+ uses READ_MEDIA_AUDIO,
/// older versions fall back to storage.
Future<bool> ensureAudioPermission() async {
  if (!Platform.isAndroid) return true;
  if ((await Permission.audio.request()).isGranted) return true;
  return (await Permission.storage.request()).isGranted;
}