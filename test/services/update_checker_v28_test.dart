import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v28.dart';

void main() {
  test('UpdateCheckerV28 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV28(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 30, "versionName": "1.6.7", "apkUrl": "https://example.com/tv_remote_v29.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(30));
    expect(info.versionName, equals('1.6.7'));
  });

  test('UpdateCheckerV28 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV28(
      fetcher: (_) async =>
          '{"versionCode": 29, "versionName": "1.6.6", "apkUrl": "https://example.com/tv_remote_v28.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
