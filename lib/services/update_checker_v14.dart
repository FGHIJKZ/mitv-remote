import 'dart:convert';
import 'dart:io';

class AppUpdateInfoV14 {
  const AppUpdateInfoV14({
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

class UpdateCheckerV14 {
  UpdateCheckerV14({Future<String?> Function(String url)? fetcher})
      : _fetcher = fetcher ?? _defaultHttpGet;

  static const int currentVersionCode = 15;
  static const String currentVersionName = '1.5.2';
  static const String defaultManifestUrl =
      'https://raw.githubusercontent.com/FGHIJKZ/mitv-remote/main/update.json';

  final Future<String?> Function(String url) _fetcher;

  Future<AppUpdateInfoV14?> checkForUpdate({String url = defaultManifestUrl}) async {
    try {
      final sep = url.contains('?') ? '&' : '?';
      final cacheBustedUrl = '$url${sep}t=${DateTime.now().millisecondsSinceEpoch}';
      final body = await _fetcher(cacheBustedUrl);
      if (body == null || body.trim().isEmpty) return null;
      return parseIfNewer(body, currentVersionCode: currentVersionCode);
    } catch (_) {
      return null;
    }
  }

  static AppUpdateInfoV14? parseIfNewer(
    String rawJson, {
    int currentVersionCode = UpdateCheckerV14.currentVersionCode,
  }) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) return null;
      final remoteCode = (decoded['versionCode'] as num?)?.toInt();
      final remoteName = decoded['versionName'] as String?;
      final apkUrl = decoded['apkUrl'] as String?;
      final notes = (decoded['notes'] as String?) ?? '';
      if (remoteCode == null || remoteName == null || apkUrl == null || apkUrl.isEmpty) {
        return null;
      }
      if (remoteCode <= currentVersionCode) return null;
      return AppUpdateInfoV14(
        versionCode: remoteCode,
        versionName: remoteName,
        apkUrl: apkUrl,
        notes: notes,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<String?> _defaultHttpGet(String url) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final req = await client.getUrl(Uri.parse(url));
      req.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
      req.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final res = await req.close().timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      return await res.transform(utf8.decoder).join();
    } finally {
      client.close(force: true);
    }
  }
}
