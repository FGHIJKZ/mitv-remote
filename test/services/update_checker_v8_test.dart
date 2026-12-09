import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v8.dart';

void main() {
  test('UpdateCheckerV8 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV8(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 10, "versionName": "1.3.0", "notes": "ใหม่", "apkUrl": "https://example.com/v9.apk"}';
      },
    );

    final info = await checker.checkForUpdate();
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, 10);
    expect(info.versionName, '1.3.0');
  });

  test('UpdateCheckerV8 ignores same or older versionCode', () {
    const raw = '{"versionCode": 9, "versionName": "1.2.6", "apkUrl": "https://example.com/v8.apk"}';
    expect(UpdateCheckerV8.parseIfNewer(raw, currentVersionCode: 9), isNull);
  });
}
