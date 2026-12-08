import 'dart:convert';

class AppShortcut {
  const AppShortcut({
    required this.id,
    required this.label,
    required this.appLink,
    required this.iconKey,
    required this.brandColorHex,
  });

  final String id;
  final String label;
  final String appLink;
  final String iconKey;
  final int brandColorHex;

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'appLink': appLink,
        'iconKey': iconKey,
        'brandColorHex': brandColorHex,
      };

  factory AppShortcut.fromJson(Map<String, dynamic> json) => AppShortcut(
        id: json['id'] as String,
        label: json['label'] as String,
        appLink: json['appLink'] as String,
        iconKey: (json['iconKey'] as String?) ?? 'apps',
        brandColorHex: (json['brandColorHex'] as int?) ?? 0xFF38BDF8,
      );

  static const List<AppShortcut> presets = [
    AppShortcut(
      id: 'youtube',
      label: 'YouTube',
      appLink: 'https://www.youtube.com',
      iconKey: 'play_circle',
      brandColorHex: 0xFFFF0033,
    ),
    AppShortcut(
      id: 'netflix',
      label: 'Netflix',
      appLink: 'https://www.netflix.com',
      iconKey: 'movie',
      brandColorHex: 0xFFE50914,
    ),
    AppShortcut(
      id: 'disney_hotstar',
      label: 'Disney+',
      appLink: 'https://www.hotstar.com',
      iconKey: 'auto_awesome',
      brandColorHex: 0xFF1D4ED8,
    ),
    AppShortcut(
      id: 'prime_video',
      label: 'Prime Video',
      appLink: 'https://app.primevideo.com',
      iconKey: 'smart_display',
      brandColorHex: 0xFF00A8E1,
    ),
    AppShortcut(
      id: 'trueid',
      label: 'TrueID TV',
      appLink: 'https://tv.trueid.net',
      iconKey: 'live_tv',
      brandColorHex: 0xFFEA580C,
    ),
    AppShortcut(
      id: 'viu',
      label: 'Viu',
      appLink: 'https://www.viu.com',
      iconKey: 'ondemand_video',
      brandColorHex: 0xFFF59E0B,
    ),
    AppShortcut(
      id: 'bilibili',
      label: 'Bilibili',
      appLink: 'https://www.bilibili.tv',
      iconKey: 'tv',
      brandColorHex: 0xFF00AEEC,
    ),
    AppShortcut(
      id: 'spotify',
      label: 'Spotify',
      appLink: 'https://open.spotify.com',
      iconKey: 'music_note',
      brandColorHex: 0xFF1DB954,
    ),
  ];

  static List<AppShortcut> defaultFour() => presets.take(4).toList(growable: false);

  static String encodeList(List<AppShortcut> shortcuts) =>
      jsonEncode(shortcuts.map((s) => s.toJson()).toList());

  static List<AppShortcut> decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return defaultFour();
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final items = decoded
          .whereType<Map<String, dynamic>>()
          .map(AppShortcut.fromJson)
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
