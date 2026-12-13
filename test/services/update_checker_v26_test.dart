import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v26.dart';

void main() {
  test('UpdateCheckerV26 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV26(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 28, "versionName": "1.6.5", "apkUrl": "https://example.com/tv_remote_v27.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(28));
    expect(info.versionName, equals('1.6.5'));
  });

  test('UpdateCheckerV26 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV26(
      fetcher: (_) async =>
          '{"versionCode": 27, "versionName": "1.6.4", "apkUrl": "https://example.com/tv_remote_v26.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
