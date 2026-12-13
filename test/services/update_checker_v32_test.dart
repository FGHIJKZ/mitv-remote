import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/update_checker_v32.dart';

void main() {
  test('UpdateCheckerV32 detects newer versionCode and appends cache-busting query', () async {
    String? requestedUrl;
    final checker = UpdateCheckerV32(
      fetcher: (url) async {
        requestedUrl = url;
        return '{"versionCode": 34, "versionName": "1.7.1", "apkUrl": "https://example.com/tv_remote_v33.apk", "notes": "test"}';
      },
    );
    final info = await checker.checkForUpdate(url: 'https://example.com/update.json');
    expect(requestedUrl, contains('?t='));
    expect(info, isNotNull);
    expect(info!.versionCode, equals(34));
    expect(info.versionName, equals('1.7.1'));
  });

  test('UpdateCheckerV32 ignores same or older versionCode', () async {
    final checker = UpdateCheckerV32(
      fetcher: (_) async =>
          '{"versionCode": 33, "versionName": "1.7.0", "apkUrl": "https://example.com/tv_remote_v32.apk"}',
    );
    final info = await checker.checkForUpdate();
    expect(info, isNull);
  });
}
