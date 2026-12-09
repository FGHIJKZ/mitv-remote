import 'app_shortcut_v2.dart';

abstract final class AppShortcutV6 {
  static const List<AppShortcutV2> presets = [
    ...AppShortcutV2.presets,
    AppShortcutV2(
      id: 'ais_play',
      label: 'AIS PLAY',
      packageName: 'com.ais.mimo.eservice.aisplaytv',
      launchStrategy: AppLaunchStrategy.appLink,
      appLink: 'https://aisplay.ais.co.th',
      brandColorHex: 0xFF84CC16,
    ),
    AppShortcutV2(
      id: 'monomax',
      label: 'MONOMAX',
      packageName: 'com.monomax.androidtv',
      launchStrategy: AppLaunchStrategy.appLink,
      appLink: 'https://www.monomax.me',
      brandColorHex: 0xFFEA580C,
    ),
    AppShortcutV2(
      id: 'oned',
      label: 'oneD',
      packageName: 'com.one31.oned.tv',
      launchStrategy: AppLaunchStrategy.appLink,
      appLink: 'https://www.oned.net',
      brandColorHex: 0xFFA855F7,
    ),
  ];
}
