/// 65000 -> "1:05", 3725000 -> "1:02:05".
String formatDuration(int ms) {
  final total = Duration(milliseconds: ms).inSeconds;
  final h = total ~/ 3600;
  final m = (total % 3600) ~/ 60;
  final s = total % 60;
  final ss = s.toString().padLeft(2, '0');
  if (h > 0) return '$h:${m.toString().padLeft(2, '0')}:$ss';
  return '$m:$ss';
}