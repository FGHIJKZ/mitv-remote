import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v3.dart';

void main() {
  group('UpdateCheckerV3 manifest parsing', () {
    test('detects newer versionCode and parses changelog and apkUrl', () {
      const jsonStr = '''
      {
        "versionCode": 4,
        "versionName": "1.3.0",
        "notes": "ปรับปรุงความเสถียร",
        "apkUrl": "https://raw.githubusercontent.com/FGHIJKZ/mitv-remote/main/releases/tv_remote_v4.apk"
      }
      ''';
      final info = UpdateCheckerV3.parseIfNewer(jsonStr, currentVersionCode: 3);
      expect(info, isNotNull);
      expect(info!.versionCode, equals(4));
      expect(info.versionName, equals('1.3.0'));
      expect(info.notes, equals('ปรับปรุงความเสถียร'));
      expect(info.apkUrl, contains('tv_remote_v4.apk'));
    });

    test('returns null when remote versionCode is equal or older', () {
      const jsonStr = '{"versionCode": 3, "versionName": "1.2.0", "apkUrl": "https://example.com/a.apk"}';
      expect(UpdateCheckerV3.parseIfNewer(jsonStr, currentVersionCode: 3), isNull);
      expect(UpdateCheckerV3.parseIfNewer(jsonStr, currentVersionCode: 5), isNull);
    });

    test('returns null on malformed JSON or missing apkUrl', () {
      expect(UpdateCheckerV3.parseIfNewer('not json', currentVersionCode: 3), isNull);
      expect(UpdateCheckerV3.parseIfNewer('{"versionCode": 4}', currentVersionCode: 3), isNull);
    });
  });
}
