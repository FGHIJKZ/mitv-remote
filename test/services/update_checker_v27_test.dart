import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v27.dart';

void main() {
  test('UpdateCheckerV27 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV27(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 29, "versionName": "1.6.6", "apkUrl": "https://example.com/tv_remote_v28.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(29));
    expect(info.versionName, equals('1.6.6'));
  });

  test('UpdateCheckerV27 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV27(
      fetcher: (_) async =>
          '{"versionCode": 28, "versionName": "1.6.5", "apkUrl": "https://example.com/tv_remote_v27.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
