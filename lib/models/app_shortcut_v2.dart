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
    this.localIconPath,
    this.brandColorHex = 0xFF38BDF8,
  });

  final String id;
  final String label;
  final String packageName;
  final AppLaunchStrategy launchStrategy;
  final String appLink;
  final int homeSlotIndex;
  final String? assetPath;
  final String? localIconPath;
  final int brandColorHex;

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'packageName': packageName,
        'launchStrategy': launchStrategy.name,
        'appLink': appLink,
        'homeSlotIndex': homeSlotIndex,
        'assetPath': assetPath,
        'localIconPath': localIconPath,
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
      localIconPath: json['localIconPath'] as String?,
      brandColorHex: (json['brandColorHex'] as int?) ?? 0xFF38BDF8,
    );
  }

  static const List<AppShortcutV2> presets = [
    // Page 1 (3x2 = 6 cards): 4 core apps + Netflix & Disney+
    AppShortcutV2(
      id: 'yamby',
      label: 'Yamby',
      packageName: 'com.hush.yamby',
      launchStrategy: AppLaunchStrategy.homeRowSlot,
      homeSlotIndex: 0,
      assetPath: 'assets/icons/logo_yamby.png',
      brandColorHex: 0xFFA855F7,
    ),
    AppShortcutV2(
      id: 'smarttube',
      label: 'SmartTube',
      packageName: 'org.smarttube.stable',
      launchStrategy: AppLaunchStrategy.homeRowSlot,
      homeSlotIndex: 1,
      appLink: 'vnd.youtube.launch://',
      assetPath: 'assets/icons/logo_smarttube.png',
      brandColorHex: 0xFFEF4444,
    ),
    AppShortcutV2(
      id: 'seemoviethai',
      label: 'SEEMOVIEthai',
      packageName: 'com.seemoviethai.tv',
      launchStrategy: AppLaunchStrategy.homeRowSlot,
      homeSlotIndex: 2,
      assetPath: 'assets/icons/logo_seemoviethai_icon.png',
      brandColorHex: 0xFFD97706,
    ),
    AppShortcutV2(
      id: 'playstore',
      label: 'Play Store',
      packageName: 'com.android.vending',
      launchStrategy: AppLaunchStrategy.appLink,
      appLink: 'https://play.google.com/store',
      assetPath: 'assets/icons/logo_playstore.png',
      brandColorHex: 0xFF38BDF8,
    ),
    AppShortcutV2(
      id: 'netflix',
      label: 'Netflix',
      packageName: 'com.netflix.ninja',
      launchStrategy: AppLaunchStrategy.appLink,
      appLink: 'https://www.netflix.com/title',
      assetPath: 'assets/icons/logo_netflix.png',
      brandColorHex: 0xFFE50914,
    ),
    AppShortcutV2(
      id: 'disney_hotstar',
      label: 'Disney+',
      packageName: 'in.startv.hotstar.dplus.tv',
      launchStrategy: AppLaunchStrategy.appLink,
      appLink: 'https://www.hotstar.com/th',
      assetPath: 'assets/icons/logo_disney.png',
      brandColorHex: 0xFF1D4ED8,
    ),
    // Page 2 (3x2 = 6 cards): safe https:// fallbacks (primary launch via ADB over Wi-Fi)
    AppShortcutV2(
      id: 'iqiyi',
      label: 'iQIYI',
      packageName: 'com.iqiyi.i18n.tv',
      launchStrategy: AppLaunchStrategy.appLink,
      appLink: 'https://www.iqiyi.com',
      assetPath: 'assets/icons/logo_iqiyi.png',
      brandColorHex: 0xFF16A34A,
    ),
    AppShortcutV2(
      id: 'wetv',
      label: 'WeTV',
      packageName: 'com.tencent.qqlivei18n',
      launchStrategy: AppLaunchStrategy.appLink,
      appLink: 'https://wetv.vip',
      assetPath: 'assets/icons/logo_wetv.png',
      brandColorHex: 0xFF0EA5E9,
    ),
    AppShortcutV2(
      id: 'ais_play',
      label: 'AIS PLAY',
      packageName: 'com.ais.mimo.aisplay.tv',
      launchStrategy: AppLaunchStrategy.appLink,
      appLink: 'https://aisplay.ais.co.th',
      assetPath: 'assets/icons/logo_aisplay.png',
      brandColorHex: 0xFF84CC16,
    ),
    AppShortcutV2(
      id: 'monomax',
      label: 'MONOMAX',
      packageName: 'com.monomax.tv',
      launchStrategy: AppLaunchStrategy.appLink,
      appLink: 'https://www.monomax.me',
      assetPath: 'assets/icons/logo_monomax.png',
      brandColorHex: 0xFFEA580C,
    ),
    AppShortcutV2(
      id: 'oned',
      label: 'oneD',
      packageName: 'net.oned.application',
      launchStrategy: AppLaunchStrategy.appLink,
      appLink: 'https://www.oned.net',
      assetPath: 'assets/icons/logo_oned.png',
      brandColorHex: 0xFF9333EA,
    ),
    AppShortcutV2(
      id: 'viu',
      label: 'Viu',
      packageName: 'com.viu.tv',
      launchStrategy: AppLaunchStrategy.appLink,
      appLink: 'https://www.viu.com',
      assetPath: 'assets/icons/logo_viu.png',
      brandColorHex: 0xFFEAB308,
    ),
  ];

  static final Map<String, AppShortcutV2> _presetsById = {
    for (final p in presets) p.id: p,
  };

  /// All known Android TV / regional package IDs for ADB direct launch.
  static List<String> candidatePackagesFor(AppShortcutV2 app) {
    final extras = switch (app.id) {
      'yamby' => const ['com.hush.yamby'],
      'smarttube' => const [
          'org.smarttube.stable',
          'com.teamsmart.videomanager.tv',
          'com.liskovsoft.smarttubetv.beta',
        ],
      'seemoviethai' => const ['com.seemoviethai.tv', 'com.seemoviethai.app'],
      'playstore' || 'play_store' => const ['com.android.vending'],
      'netflix' => const ['com.netflix.ninja'],
      'disney_hotstar' => const [
          'in.startv.hotstar.dplus.tv',
          'in.startv.hotstar',
          'com.disney.disneyplus',
        ],
      'iqiyi' => const ['com.iqiyi.i18n.tv', 'com.iqiyi.i18n', 'com.qiyi.video.tv'],
      'wetv' => const ['com.tencent.qqlivei18n', 'com.ktcp.video', 'com.tencent.wetv.tv'],
      'ais_play' => const ['com.ais.mimo.aisplay.tv', 'com.ais.mimo.aisplay'],
      'monomax' => const ['com.monomax.tv', 'com.doonung.dtv', 'com.monomax'],
      'oned' => const ['net.oned.application', 'com.gmm.onehd', 'com.gmm.oned'],
      'viu' => const ['com.viu.tv', 'com.vuclip.viu'],
      _ => const <String>[],
    };
    final out = <String>[];
    if (app.packageName.isNotEmpty) out.add(app.packageName);
    for (final p in extras) {
      if (!out.contains(p)) out.add(p);
    }
    return out;
  }

  static List<AppShortcutV2> defaultFour() => presets.take(4).toList(growable: false);

  static List<AppShortcutV2> defaultTwelve() => presets.take(12).toList(growable: false);

  static String friendlyAppName(String? packageName) {
    switch (packageName) {
      case 'com.hush.yamby':
        return 'Yamby';
      case 'org.smarttube.stable':
      case 'com.teamsmart.videomanager.tv':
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
      case 'in.startv.hotstar.dplus.tv':
      case 'in.startv.hotstar':
      case 'com.disney.disneyplus':
        return 'Disney+';
      case 'com.iqiyi.i18n.tv':
      case 'com.iqiyi.i18n':
        return 'iQIYI';
      case 'com.tencent.qqlivei18n':
      case 'com.ktcp.video':
        return 'WeTV';
      case 'com.ais.mimo.aisplay.tv':
      case 'com.ais.mimo.aisplay':
        return 'AIS PLAY';
      case 'com.monomax.tv':
      case 'com.doonung.dtv':
      case 'com.monomax':
        return 'MONOMAX';
      case 'net.oned.application':
      case 'com.gmm.onehd':
      case 'com.gmm.oned':
        return 'oneD';
      case 'com.viu.tv':
      case 'com.vuclip.viu':
        return 'Viu';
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
    if (raw == null || raw.isEmpty) return defaultTwelve();
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final saved = decoded
          .whereType<Map<String, dynamic>>()
          .map(AppShortcutV2.fromJson)
          .take(12)
          .map((item) {
            // Migrate away from market:// links that drop MiTV-MOOQ1's TLS socket.
            final preset = _presetsById[item.id];
            if (preset != null && item.appLink.startsWith('market://')) {
              return preset;
            }
            return item;
          })
          .toList();
      final seenIds = saved.map((s) => s.id).toSet();
      for (final preset in presets) {
        if (saved.length >= 12) break;
        if (!seenIds.contains(preset.id)) {
          saved.add(preset);
          seenIds.add(preset.id);
        }
      }
      return saved;
    } catch (_) {
      return defaultTwelve();
    }
  }
}
