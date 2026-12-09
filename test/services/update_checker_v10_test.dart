import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v10.dart';

void main() {
  test('UpdateCheckerV10 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV10(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 12, "versionName": "1.4.0", "notes": "ใหม่", "apkUrl": "https://example.com/v11.apk"}';
      },
    );

    final info = await checker.checkForUpdate();
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, 12);
  });

  test('UpdateCheckerV10 ignores same or older versionCode', () {
    const raw = '{"versionCode": 11, "versionName": "1.3.0", "apkUrl": "https://example.com/v10.apk"}';
    expect(UpdateCheckerV10.parseIfNewer(raw, currentVersionCode: 11), isNull);
  });
}
