import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v7.dart';

void main() {
  test('UpdateCheckerV7 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV7(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 9, "versionName": "1.3.0", "notes": "ใหม่", "apkUrl": "https://example.com/v8.apk"}';
      },
    );

    final info = await checker.checkForUpdate();
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, 9);
    expect(info.versionName, '1.3.0');
  });

  test('UpdateCheckerV7 ignores same or older versionCode', () {
    const raw = '{"versionCode": 8, "versionName": "1.2.5", "apkUrl": "https://example.com/v7.apk"}';
    expect(UpdateCheckerV7.parseIfNewer(raw, currentVersionCode: 8), isNull);
  });
}
