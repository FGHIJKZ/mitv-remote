import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v17.dart';

void main() {
  test('UpdateCheckerV17 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV17(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 19, "versionName": "1.6.0", "apkUrl": "https://example.com/tv_remote_v18.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(19));
    expect(info.versionName, equals('1.6.0'));
  });

  test('UpdateCheckerV17 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV17(
      fetcher: (_) async =>
          '{"versionCode": 18, "versionName": "1.5.5", "apkUrl": "https://example.com/tv_remote_v17.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
