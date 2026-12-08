import 'dart:convert';
import 'dart:io';

class AppUpdateInfo {
  const AppUpdateInfo({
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

class UpdateCheckerV3 {
  UpdateCheckerV3({ManifestFetcher? fetcher}) : _fetcher = fetcher ?? _httpGet;

  static const int currentVersionCode = 3;
  static const String currentVersionName = '1.2.0';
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

  static AppUpdateInfo? parseIfNewer(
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
      return AppUpdateInfo(
        versionCode: code,
        versionName: name.isEmpty ? '$code' : name,
        apkUrl: apkUrl,
        notes: notes,
      );
    } catch (_) {
      return null;
    }
  }

  Future<AppUpdateInfo?> checkForUpdate({String url = defaultManifestUrl}) async {
    final raw = await _fetcher(url);
    if (raw == null || raw.isEmpty) return null;
    return parseIfNewer(raw, currentVersionCode: currentVersionCode);
  }
}
