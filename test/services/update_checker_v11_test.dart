import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v11.dart';

void main() {
  test('UpdateCheckerV11 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV11(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 13, "versionName": "1.5.0", "notes": "ใหม่", "apkUrl": "https://example.com/v12.apk"}';
      },
    );

    final info = await checker.checkForUpdate();
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, 13);
  });

  test('UpdateCheckerV11 ignores same or older versionCode', () {
    const raw = '{"versionCode": 12, "versionName": "1.4.0", "apkUrl": "https://example.com/v11.apk"}';
    expect(UpdateCheckerV11.parseIfNewer(raw, currentVersionCode: 12), isNull);
  });
}
