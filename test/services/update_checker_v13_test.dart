import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v13.dart';

void main() {
  test('UpdateCheckerV13 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV13(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 15, "versionName": "1.6.0", "apkUrl": "https://example.com/tv_remote_v14.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(15));
    expect(info.versionName, equals('1.6.0'));
  });

  test('UpdateCheckerV13 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV13(
      fetcher: (_) async =>
          '{"versionCode": 14, "versionName": "1.5.1", "apkUrl": "https://example.com/tv_remote_v13.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
