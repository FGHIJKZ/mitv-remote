import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/models/app_shortcut.dart';

void main() {
  group('AppShortcut defaults & persistence', () {
    test('provides 4 main app shortcuts by default', () {
      final defaults = AppShortcut.defaultFour();
      expect(defaults.length, equals(4));
      expect(defaults.map((e) => e.id), equals(['youtube', 'netflix', 'disney_hotstar', 'prime_video']));
      expect(defaults.every((e) => e.appLink.startsWith('https://')), isTrue);
    });

    test('serializes and deserializes 4 custom shortcut slots', () {
      final list = [
        AppShortcut.defaultFour()[0],
        AppShortcut.presets.firstWhere((p) => p.id == 'trueid'),
        AppShortcut.defaultFour()[2],
        const AppShortcut(
          id: 'custom_1',
          label: 'Twitch',
          appLink: 'https://www.twitch.tv',
          iconKey: 'live_tv',
          brandColorHex: 0xFF9146FF,
        ),
      ];
      final encoded = AppShortcut.encodeList(list);
      final decoded = AppShortcut.decodeList(encoded);
      expect(decoded.length, equals(4));
      expect(decoded[1].id, equals('trueid'));
      expect(decoded[3].appLink, equals('https://www.twitch.tv'));
    });

    test('falls back to defaultFour on invalid JSON', () {
      expect(AppShortcut.decodeList('not-json').length, equals(4));
    });
  });
}
