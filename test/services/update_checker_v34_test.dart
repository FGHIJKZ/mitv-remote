import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v34.dart';

void main() {
  test('UpdateCheckerV34 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV34(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 36, "versionName": "1.7.3", "apkUrl": "https://example.com/tv_remote_v35.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(36));
    expect(info.versionName, equals('1.7.3'));
  });

  test('UpdateCheckerV34 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV34(
      fetcher: (_) async =>
          '{"versionCode": 35, "versionName": "1.7.2", "apkUrl": "https://example.com/tv_remote_v34.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
