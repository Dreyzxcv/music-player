import 'package:flutter_test/flutter_test.dart';
import 'package:melody/core/utils/format.dart';

void main() {
  test('formats durations', () {
    expect(formatDuration(0), '0:00');
    expect(formatDuration(65000), '1:05');
    expect(formatDuration(3725000), '1:02:05');
  });
}