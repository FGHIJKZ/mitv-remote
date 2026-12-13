import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v25.dart';

void main() {
  test('UpdateCheckerV25 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV25(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 27, "versionName": "1.6.4", "apkUrl": "https://example.com/tv_remote_v26.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(27));
    expect(info.versionName, equals('1.6.4'));
  });

  test('UpdateCheckerV25 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV25(
      fetcher: (_) async =>
          '{"versionCode": 26, "versionName": "1.6.3", "apkUrl": "https://example.com/tv_remote_v25.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
