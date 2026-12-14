import 'package:flutter_test/flutter_test.dart';
import 'package:melody/features/library/domain/filename_parser.dart';

void main() {
  test('splits "Artist - Title"', () {
    final r = parseFileName('Caramella Girls - Caramelldansen (Original).mp3');
    expect(r.artist, 'Caramella Girls');
    expect(r.title, 'Caramelldansen (Original)');
  });

  test('strips a leading track number', () {
    final r = parseFileName('01 - Song Name.mp3');
    expect(r.artist, isNull);
    expect(r.title, 'Song Name');
  });

  test('plain name becomes the title', () {
    final r = parseFileName('Just A Title.flac');
    expect(r.artist, isNull);
    expect(r.title, 'Just A Title');
  });

  test('a title that is only digits is kept', () {
    expect(parseFileName('1999.mp3').title, '1999');
  });
}