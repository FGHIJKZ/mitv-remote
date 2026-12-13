import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v35.dart';

void main() {
  test('UpdateCheckerV35 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV35(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 37, "versionName": "1.7.4", "apkUrl": "https://example.com/tv_remote_v36.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(37));
    expect(info.versionName, equals('1.7.4'));
  });

  test('UpdateCheckerV35 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV35(
      fetcher: (_) async =>
          '{"versionCode": 36, "versionName": "1.7.3", "apkUrl": "https://example.com/tv_remote_v35.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
