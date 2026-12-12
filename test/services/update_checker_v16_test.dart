import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v16.dart';

void main() {
  test('UpdateCheckerV16 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV16(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 18, "versionName": "1.6.0", "apkUrl": "https://example.com/tv_remote_v17.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(18));
    expect(info.versionName, equals('1.6.0'));
  });

  test('UpdateCheckerV16 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV16(
      fetcher: (_) async =>
          '{"versionCode": 17, "versionName": "1.5.4", "apkUrl": "https://example.com/tv_remote_v16.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
