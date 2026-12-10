import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v14.dart';

void main() {
  test('UpdateCheckerV14 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV14(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 16, "versionName": "1.6.0", "apkUrl": "https://example.com/tv_remote_v15.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(16));
    expect(info.versionName, equals('1.6.0'));
  });

  test('UpdateCheckerV14 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV14(
      fetcher: (_) async =>
          '{"versionCode": 15, "versionName": "1.5.2", "apkUrl": "https://example.com/tv_remote_v14.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
