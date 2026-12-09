import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v9.dart';

void main() {
  test('UpdateCheckerV9 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV9(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 11, "versionName": "1.3.0", "notes": "ใหม่", "apkUrl": "https://example.com/v10.apk"}';
      },
    );

    final info = await checker.checkForUpdate();
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, 11);
  });

  test('UpdateCheckerV9 ignores same or older versionCode', () {
    const raw = '{"versionCode": 10, "versionName": "1.2.7", "apkUrl": "https://example.com/v9.apk"}';
    expect(UpdateCheckerV9.parseIfNewer(raw, currentVersionCode: 10), isNull);
  });
}
