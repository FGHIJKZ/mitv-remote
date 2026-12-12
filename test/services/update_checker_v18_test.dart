import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v18.dart';

void main() {
  test('UpdateCheckerV18 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV18(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 20, "versionName": "1.6.0", "apkUrl": "https://example.com/tv_remote_v19.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(20));
    expect(info.versionName, equals('1.6.0'));
  });

  test('UpdateCheckerV18 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV18(
      fetcher: (_) async =>
          '{"versionCode": 19, "versionName": "1.5.6", "apkUrl": "https://example.com/tv_remote_v18.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
