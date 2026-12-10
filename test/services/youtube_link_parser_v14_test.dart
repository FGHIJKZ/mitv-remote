import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/youtube_link_parser_v14.dart';

void main() {
  group('YoutubeLinkParserV14', () {
    test('extracts and formats youtu.be link as SmartTube youtube://play URI with timestamp', () {
      const shared = 'ดูคลิปนี้สิ https://youtu.be/dQw4w9WgXcQ?si=abc&t=42s สนุกมาก';
      expect(
        YoutubeLinkParserV14.extractNormalizedUrl(shared),
        equals('youtube://play?v=dQw4w9WgXcQ&t=42s'),
      );
    });

    test('supports watch, shorts, live, mobile, and music YouTube URLs', () {
      expect(
        YoutubeLinkParserV14.extractNormalizedUrl('https://m.youtube.com/watch?v=abcdefghijk&feature=share'),
        equals('youtube://play?v=abcdefghijk'),
      );
      expect(
        YoutubeLinkParserV14.extractNormalizedUrl('https://youtube.com/shorts/1234567890A?feature=share'),
        equals('youtube://play?v=1234567890A'),
      );
      expect(
        YoutubeLinkParserV14.extractNormalizedUrl('https://www.youtube.com/live/ZXCVBNM1234'),
        equals('youtube://play?v=ZXCVBNM1234'),
      );
      expect(
        YoutubeLinkParserV14.extractNormalizedUrl('https://music.youtube.com/watch?v=qWeRtYuIoP1'),
        equals('youtube://play?v=qWeRtYuIoP1'),
      );
    });

    test('returns null for non-YouTube URLs or invalid video IDs', () {
      expect(YoutubeLinkParserV14.extractNormalizedUrl('https://example.com/watch?v=dQw4w9WgXcQ'), isNull);
      expect(YoutubeLinkParserV14.extractNormalizedUrl('https://youtu.be/short'), isNull);
      expect(YoutubeLinkParserV14.extractNormalizedUrl('hello world'), isNull);
    });
  });
}
