import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v12.dart';

void main() {
  test('UpdateCheckerV12 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV12(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 14, "versionName": "1.6.0", "apkUrl": "https://example.com/tv_remote_v13.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(14));
    expect(info.versionName, equals('1.6.0'));
  });

  test('UpdateCheckerV12 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV12(
      fetcher: (_) async =>
          '{"versionCode": 13, "versionName": "1.5.0", "apkUrl": "https://example.com/tv_remote_v12.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
