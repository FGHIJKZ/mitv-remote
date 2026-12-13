import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v24.dart';

void main() {
  test('UpdateCheckerV24 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV24(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 26, "versionName": "1.6.3", "apkUrl": "https://example.com/tv_remote_v25.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(26));
    expect(info.versionName, equals('1.6.3'));
  });

  test('UpdateCheckerV24 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV24(
      fetcher: (_) async =>
          '{"versionCode": 25, "versionName": "1.6.2", "apkUrl": "https://example.com/tv_remote_v24.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
