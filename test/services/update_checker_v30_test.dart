import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v30.dart';

void main() {
  test('UpdateCheckerV30 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV30(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 32, "versionName": "1.6.9", "apkUrl": "https://example.com/tv_remote_v31.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(32));
    expect(info.versionName, equals('1.6.9'));
  });

  test('UpdateCheckerV30 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV30(
      fetcher: (_) async =>
          '{"versionCode": 31, "versionName": "1.6.8", "apkUrl": "https://example.com/tv_remote_v30.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
