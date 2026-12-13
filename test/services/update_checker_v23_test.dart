import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v23.dart';

void main() {
  test('UpdateCheckerV23 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV23(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 25, "versionName": "1.6.2", "apkUrl": "https://example.com/tv_remote_v24.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(25));
    expect(info.versionName, equals('1.6.2'));
  });

  test('UpdateCheckerV23 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV23(
      fetcher: (_) async =>
          '{"versionCode": 24, "versionName": "1.6.1", "apkUrl": "https://example.com/tv_remote_v23.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
