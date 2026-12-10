import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v15.dart';

void main() {
  test('UpdateCheckerV15 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV15(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 17, "versionName": "1.6.0", "apkUrl": "https://example.com/tv_remote_v16.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(17));
    expect(info.versionName, equals('1.6.0'));
  });

  test('UpdateCheckerV15 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV15(
      fetcher: (_) async =>
          '{"versionCode": 16, "versionName": "1.5.3", "apkUrl": "https://example.com/tv_remote_v15.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
