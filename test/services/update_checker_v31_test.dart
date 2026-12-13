import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v31.dart';

void main() {
  test('UpdateCheckerV31 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV31(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 33, "versionName": "1.7.0", "apkUrl": "https://example.com/tv_remote_v32.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(33));
    expect(info.versionName, equals('1.7.0'));
  });

  test('UpdateCheckerV31 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV31(
      fetcher: (_) async =>
          '{"versionCode": 32, "versionName": "1.6.9", "apkUrl": "https://example.com/tv_remote_v31.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
