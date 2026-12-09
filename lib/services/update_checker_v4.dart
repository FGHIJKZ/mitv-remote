import 'dart:convert';
import 'dart:io';

class AppUpdateInfoV4 {
  const AppUpdateInfoV4({
    required this.versionCode,
    required this.versionName,
    required this.apkUrl,
    this.notes = '',
  });

  final int versionCode;
  final String versionName;
  final String apkUrl;
  final String notes;
}

typedef ManifestFetcher = Future<String?> Function(String url);

class UpdateCheckerV4 {
  UpdateCheckerV4({ManifestFetcher? fetcher}) : _fetcher = fetcher ?? _httpGet;

  static const int currentVersionCode = 5;
  static const String currentVersionName = '1.2.2';
  static const String defaultManifestUrl =
      'https://raw.githubusercontent.com/FGHIJKZ/mitv-remote/main/update.json';

  final ManifestFetcher _fetcher;

  static Future<String?> _httpGet(String url) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final req = await client.getUrl(Uri.parse(url));
      final resp = await req.close().timeout(const Duration(seconds: 6));
      if (resp.statusCode != 200) return null;
      return await resp.transform(utf8.decoder).join();
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  static AppUpdateInfoV4? parseIfNewer(
    String rawJson, {
    int currentVersionCode = currentVersionCode,
  }) {
    try {
      final map = jsonDecode(rawJson) as Map<String, dynamic>;
      final code = map['versionCode'] as int?;
      final name = (map['versionName'] as String?) ?? '';
      final apkUrl = (map['apkUrl'] as String?) ?? '';
      final notes = (map['notes'] as String?) ?? '';
      if (code == null || code <= currentVersionCode || apkUrl.isEmpty) {
        return null;
      }
      return AppUpdateInfoV4(
        versionCode: code,
        versionName: name.isEmpty ? '$code' : name,
        apkUrl: apkUrl,
        notes: notes,
      );
    } catch (_) {
      return null;
    }
  }

  Future<AppUpdateInfoV4?> checkForUpdate({String url = defaultManifestUrl}) async {
    final raw = await _fetcher(url);
    if (raw == null || raw.isEmpty) return null;
    return parseIfNewer(raw, currentVersionCode: currentVersionCode);
  }
}
