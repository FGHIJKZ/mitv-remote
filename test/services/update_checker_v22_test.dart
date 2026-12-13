import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v22.dart';

void main() {
  test('UpdateCheckerV22 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV22(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 24, "versionName": "1.6.1", "apkUrl": "https://example.com/tv_remote_v23.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(24));
    expect(info.versionName, equals('1.6.1'));
  });

  test('UpdateCheckerV22 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV22(
      fetcher: (_) async =>
          '{"versionCode": 23, "versionName": "1.6.0", "apkUrl": "https://example.com/tv_remote_v22.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
