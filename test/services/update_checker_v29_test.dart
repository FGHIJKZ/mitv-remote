import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v29.dart';

void main() {
  test('UpdateCheckerV29 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV29(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 31, "versionName": "1.6.8", "apkUrl": "https://example.com/tv_remote_v30.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(31));
    expect(info.versionName, equals('1.6.8'));
  });

  test('UpdateCheckerV29 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV29(
      fetcher: (_) async =>
          '{"versionCode": 30, "versionName": "1.6.7", "apkUrl": "https://example.com/tv_remote_v29.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
