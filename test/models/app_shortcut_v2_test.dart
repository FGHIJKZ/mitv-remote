import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/models/app_shortcut_v2.dart';

void main() {
  group('AppShortcutV2 defaults & assets', () {
    test('provides the 4 TV apps with original icon assets and correct package names', () {
      final defaults = AppShortcutV2.defaultFour();
      expect(defaults.length, equals(4));
      expect(
        defaults.map((e) => e.packageName),
        equals([
          'com.hush.yamby',
          'org.smarttube.stable',
          'com.seemoviethai.tv',
          'com.android.vending',
        ]),
      );
      expect(
        defaults.map((e) => e.assetPath),
        equals([
          'assets/icons/yamby.png',
          'assets/icons/smarttube.png',
          'assets/icons/seemoviethai.webp',
          'assets/icons/playstore.webp',
        ]),
      );
      expect(defaults[3].appLink, equals('https://play.google.com/store'));
    });

    test('maps package names to readable Thai/app display titles', () {
      expect(AppShortcutV2.friendlyAppName('com.hush.yamby'), equals('Yamby'));
      expect(AppShortcutV2.friendlyAppName('org.smarttube.stable'), equals('SmartTube'));
      expect(AppShortcutV2.friendlyAppName('com.seemoviethai.tv'), equals('SEEMOVIEthai'));
      expect(AppShortcutV2.friendlyAppName('com.android.vending'), equals('Google Play Store'));
      expect(AppShortcutV2.friendlyAppName('com.gathin.tvhome'), equals('หน้าหลักทีวี'));
    });

    test('round-trips JSON and falls back cleanly', () {
      final encoded = AppShortcutV2.encodeList(AppShortcutV2.defaultFour());
      final decoded = AppShortcutV2.decodeList(encoded);
      expect(decoded.length, equals(4));
      expect(decoded[0].packageName, equals('com.hush.yamby'));
      expect(AppShortcutV2.decodeList('bad-json').length, equals(4));
    });
  });
}
