import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v20.dart';

void main() {
  test('UpdateCheckerV20 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV20(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 22, "versionName": "1.6.0", "apkUrl": "https://example.com/tv_remote_v21.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(22));
    expect(info.versionName, equals('1.6.0'));
  });

  test('UpdateCheckerV20 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV20(
      fetcher: (_) async =>
          '{"versionCode": 21, "versionName": "1.5.8", "apkUrl": "https://example.com/tv_remote_v20.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
