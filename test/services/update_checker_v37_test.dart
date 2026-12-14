import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v37.dart';

void main() {
  test('UpdateCheckerV37 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV37(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 39, "versionName": "1.7.6", "apkUrl": "https://example.com/tv_remote_v38.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(39));
    expect(info.versionName, equals('1.7.6'));
  });

  test('UpdateCheckerV37 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV37(
      fetcher: (_) async =>
          '{"versionCode": 38, "versionName": "1.7.5", "apkUrl": "https://example.com/tv_remote_v37.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
