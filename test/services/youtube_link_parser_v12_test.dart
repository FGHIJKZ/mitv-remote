import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/youtube_link_parser_v12.dart';

void main() {
  group('YoutubeLinkParserV12', () {
    test('extracts and normalizes youtu.be link with title text and timestamp', () {
      const shared = 'ดูคลิปนี้สิ https://youtu.be/dQw4w9WgXcQ?si=abc&t=42s สนุกมาก';
      expect(
        YoutubeLinkParserV12.extractNormalizedUrl(shared),
        equals('https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=42s'),
      );
    });

    test('supports watch, shorts, live, mobile, and music YouTube URLs', () {
      expect(
        YoutubeLinkParserV12.extractNormalizedUrl('https://m.youtube.com/watch?v=abcdefghijk&feature=share'),
        equals('https://www.youtube.com/watch?v=abcdefghijk'),
      );
      expect(
        YoutubeLinkParserV12.extractNormalizedUrl('https://youtube.com/shorts/1234567890A?feature=share'),
        equals('https://www.youtube.com/watch?v=1234567890A'),
      );
      expect(
        YoutubeLinkParserV12.extractNormalizedUrl('https://www.youtube.com/live/ZXCVBNM1234'),
        equals('https://www.youtube.com/watch?v=ZXCVBNM1234'),
      );
      expect(
        YoutubeLinkParserV12.extractNormalizedUrl('https://music.youtube.com/watch?v=qWeRtYuIoP1'),
        equals('https://www.youtube.com/watch?v=qWeRtYuIoP1'),
      );
    });

    test('returns null for non-YouTube URLs or invalid video IDs', () {
      expect(YoutubeLinkParserV12.extractNormalizedUrl('https://example.com/watch?v=dQw4w9WgXcQ'), isNull);
      expect(YoutubeLinkParserV12.extractNormalizedUrl('https://youtu.be/short'), isNull);
      expect(YoutubeLinkParserV12.extractNormalizedUrl('hello world'), isNull);
    });
  });
}
