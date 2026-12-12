import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v19.dart';

void main() {
  test('UpdateCheckerV19 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV19(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 21, "versionName": "1.6.0", "apkUrl": "https://example.com/tv_remote_v20.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(21));
    expect(info.versionName, equals('1.6.0'));
  });

  test('UpdateCheckerV19 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV19(
      fetcher: (_) async =>
          '{"versionCode": 20, "versionName": "1.5.7", "apkUrl": "https://example.com/tv_remote_v19.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
