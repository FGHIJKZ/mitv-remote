import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/models/app_shortcut_v2.dart';

void main() {
  group('AppShortcutV2 defaults & assets', () {
    test('provides all 12 TV apps with valid assets, package names, and App Links', () {
      final defaults = AppShortcutV2.defaultTwelve();
      expect(defaults.length, equals(12));
      expect(
        defaults.take(4).map((e) => e.packageName),
        equals([
          'com.hush.yamby',
          'org.smarttube.stable',
          'com.seemoviethai.tv',
          'com.android.vending',
        ]),
      );
      expect(defaults[3].appLink, equals('https://play.google.com/store'));
      expect(defaults[4].id, equals('netflix'));
      expect(defaults[4].appLink, equals('https://www.netflix.com/title'));
      expect(defaults[5].id, equals('disney_hotstar'));
      expect(defaults[6].id, equals('iqiyi'));
      expect(defaults[6].appLink, equals('https://www.iqiyi.com'));
      expect(AppShortcutV2.candidatePackagesFor(defaults[6]), contains('com.iqiyi.i18n.tv'));
      expect(defaults[7].id, equals('wetv'));
      expect(defaults[8].id, equals('ais_play'));
      expect(defaults[9].id, equals('monomax'));
      expect(defaults[10].id, equals('oned'));
      expect(defaults[11].id, equals('viu'));
    });

    test('maps package names to readable Thai/app display titles', () {
      expect(AppShortcutV2.friendlyAppName('com.hush.yamby'), equals('Yamby'));
      expect(AppShortcutV2.friendlyAppName('org.smarttube.stable'), equals('SmartTube'));
      expect(AppShortcutV2.friendlyAppName('com.seemoviethai.tv'), equals('SEEMOVIEthai'));
      expect(AppShortcutV2.friendlyAppName('com.android.vending'), equals('Google Play Store'));
      expect(AppShortcutV2.friendlyAppName('com.netflix.ninja'), equals('Netflix'));
      expect(AppShortcutV2.friendlyAppName('com.viu.tv'), equals('Viu'));
      expect(AppShortcutV2.friendlyAppName('com.gathin.tvhome'), equals('หน้าหลักทีวี'));
    });

    test('round-trips JSON, migrates saved 4-card list to 12, and falls back cleanly', () {
      final encodedFour = AppShortcutV2.encodeList(AppShortcutV2.defaultFour());
      final migrated = AppShortcutV2.decodeList(encodedFour);
      expect(migrated.length, equals(12));
      expect(migrated[0].packageName, equals('com.hush.yamby'));
      expect(migrated[4].id, equals('netflix'));
      expect(AppShortcutV2.decodeList('bad-json').length, equals(12));
    });
  });
}
