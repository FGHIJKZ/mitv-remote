import 'dart:convert';

enum AppLaunchStrategy { appLink, homeRowSlot }

class AppShortcutV2 {
  const AppShortcutV2({
    required this.id,
    required this.label,
    required this.packageName,
    required this.launchStrategy,
    this.appLink = '',
    this.homeSlotIndex = 0,
    this.assetPath,
    this.brandColorHex = 0xFF38BDF8,
  });

  final String id;
  final String label;
  final String packageName;
  final AppLaunchStrategy launchStrategy;
  final String appLink;
  final int homeSlotIndex;
  final String? assetPath;
  final int brandColorHex;

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'packageName': packageName,
        'launchStrategy': launchStrategy.name,
        'appLink': appLink,
        'homeSlotIndex': homeSlotIndex,
        'assetPath': assetPath,
        'brandColorHex': brandColorHex,
      };

  factory AppShortcutV2.fromJson(Map<String, dynamic> json) {
    final strategyName = json['launchStrategy'] as String?;
    final strategy = strategyName == AppLaunchStrategy.homeRowSlot.name
        ? AppLaunchStrategy.homeRowSlot
        : AppLaunchStrategy.appLink;
    return AppShortcutV2(
      id: json['id'] as String,
      label: json['label'] as String,
      packageName: (json['packageName'] as String?) ?? '',
      launchStrategy: strategy,
      appLink: (json['appLink'] as String?) ?? '',
      homeSlotIndex: (json['homeSlotIndex'] as int?) ?? 0,
      assetPath: json['assetPath'] as String?,
      brandColorHex: (json['brandColorHex'] as int?) ?? 0xFF38BDF8,
    );
  }

  static const List<AppShortcutV2> presets = [
    AppShortcutV2(
      id: 'yamby',
      label: 'Yamby',
      packageName: 'com.hush.yamby',
      launchStrategy: AppLaunchStrategy.homeRowSlot,
      homeSlotIndex: 0,
      assetPath: 'assets/icons/yamby.png',
      brandColorHex: 0xFFF472B6,
    ),
    AppShortcutV2(
      id: 'smarttube',
      label: 'SmartTube',
      packageName: 'org.smarttube.stable',
      launchStrategy: AppLaunchStrategy.homeRowSlot,
      homeSlotIndex: 1,
      appLink: 'vnd.youtube.launch://',
      assetPath: 'assets/icons/smarttube.png',
      brandColorHex: 0xFFEF4444,
    ),
    AppShortcutV2(
      id: 'seemoviethai',
      label: 'SEEMOVIEthai',
      packageName: 'com.seemoviethai.tv',
      launchStrategy: AppLaunchStrategy.homeRowSlot,
      homeSlotIndex: 2,
      assetPath: 'assets/icons/seemoviethai.webp',
      brandColorHex: 0xFFF59E0B,
    ),
    AppShortcutV2(
      id: 'playstore',
      label: 'Play Store',
      packageName: 'com.android.vending',
      launchStrategy: AppLaunchStrategy.appLink,
      appLink: 'https://play.google.com/store',
      assetPath: 'assets/icons/playstore.webp',
      brandColorHex: 0xFF38BDF8,
    ),
    AppShortcutV2(
      id: 'youtube',
      label: 'YouTube',
      packageName: 'com.google.android.youtube.tv',
      launchStrategy: AppLaunchStrategy.appLink,
      appLink: 'https://www.youtube.com',
      brandColorHex: 0xFFFF0033,
    ),
    AppShortcutV2(
      id: 'netflix',
      label: 'Netflix',
      packageName: 'com.netflix.ninja',
      launchStrategy: AppLaunchStrategy.appLink,
      appLink: 'https://www.netflix.com',
      brandColorHex: 0xFFE50914,
    ),
    AppShortcutV2(
      id: 'disney_hotstar',
      label: 'Disney+',
      packageName: 'in.startv.hotstar.dplus',
      launchStrategy: AppLaunchStrategy.appLink,
      appLink: 'https://www.hotstar.com',
      brandColorHex: 0xFF3B82F6,
    ),
    AppShortcutV2(
      id: 'prime_video',
      label: 'Prime Video',
      packageName: 'com.amazon.amazonvideo.livingroom',
      launchStrategy: AppLaunchStrategy.appLink,
      appLink: 'https://app.primevideo.com',
      brandColorHex: 0xFF00A8E1,
    ),
  ];

  static List<AppShortcutV2> defaultFour() => presets.take(4).toList(growable: false);

  static String friendlyAppName(String? packageName) {
    switch (packageName) {
      case 'com.hush.yamby':
        return 'Yamby';
      case 'org.smarttube.stable':
        return 'SmartTube';
      case 'com.seemoviethai.tv':
        return 'SEEMOVIEthai';
      case 'com.android.vending':
        return 'Google Play Store';
      case 'com.gathin.tvhome':
        return 'หน้าหลักทีวี';
      case 'com.google.android.youtube.tv':
        return 'YouTube';
      case 'com.netflix.ninja':
        return 'Netflix';
      case 'com.google.android.katniss':
        return 'ค้นหา Google';
      case 'com.xiaomi.mitv.mediaexplorer':
        return 'Media Explorer';
      case 'com.mediatek.wwtv.tvcenter':
        return 'ทีวีสด';
      case null:
      case '':
      case 'com.google.android.tv.remote.service':
        return 'ทีวี';
      default:
        return packageName.split('.').last;
    }
  }

  static String encodeList(List<AppShortcutV2> shortcuts) =>
      jsonEncode(shortcuts.map((s) => s.toJson()).toList());

  static List<AppShortcutV2> decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return defaultFour();
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final items = decoded
          .whereType<Map<String, dynamic>>()
          .map(AppShortcutV2.fromJson)
          .take(4)
          .toList();
      if (items.length < 4) {
        final fallback = defaultFour();
        for (var i = items.length; i < 4; i++) {
          items.add(fallback[i]);
        }
      }
      return items;
    } catch (_) {
      return defaultFour();
    }
  }
}
