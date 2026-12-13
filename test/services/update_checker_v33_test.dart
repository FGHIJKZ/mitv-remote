import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v33.dart';

void main() {
  test('UpdateCheckerV33 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV33(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 35, "versionName": "1.7.2", "apkUrl": "https://example.com/tv_remote_v34.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(35));
    expect(info.versionName, equals('1.7.2'));
  });

  test('UpdateCheckerV33 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV33(
      fetcher: (_) async =>
          '{"versionCode": 34, "versionName": "1.7.1", "apkUrl": "https://example.com/tv_remote_v33.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
