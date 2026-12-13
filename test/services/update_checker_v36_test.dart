import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v36.dart';

void main() {
  test('UpdateCheckerV36 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV36(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 38, "versionName": "1.7.5", "apkUrl": "https://example.com/tv_remote_v37.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(38));
    expect(info.versionName, equals('1.7.5'));
  });

  test('UpdateCheckerV36 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV36(
      fetcher: (_) async =>
          '{"versionCode": 37, "versionName": "1.7.4", "apkUrl": "https://example.com/tv_remote_v36.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
