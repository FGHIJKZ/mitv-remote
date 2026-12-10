/// Extracts YouTube video IDs from shared text or clipboard strings and formats
/// them as SmartTube's custom `youtube://play?v=<videoId>` URI so Android TV
/// launches SmartTube directly instead of the preinstalled official YouTube app.
abstract final class YoutubeLinkParserV14 {
  static final RegExp _urlRegex = RegExp(
    r'https?://[^\s<>"]+',
    caseSensitive: false,
  );

  static final RegExp _videoIdRegex = RegExp(r'^[A-Za-z0-9_-]{11}$');

  /// Extracts the first valid YouTube video URL from [rawText] and normalizes
  /// it to `youtube://play?v=<videoId>` (preserving optional `t` timestamp).
  /// Returns `null` if no valid YouTube link is found.
  static String? extractNormalizedUrl(String rawText) {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) return null;

    for (final match in _urlRegex.allMatches(trimmed)) {
      final candidate = match.group(0)!.replaceAll(RegExp(r'[),.;!?]+$'), '');
      final uri = Uri.tryParse(candidate);
      if (uri == null || uri.host.isEmpty) continue;

      final host = uri.host.toLowerCase();
      String? videoId;

      if (host == 'youtu.be' || host == 'www.youtu.be') {
        if (uri.pathSegments.isNotEmpty) {
          videoId = uri.pathSegments.first;
        }
      } else if (host == 'youtube.com' ||
          host == 'www.youtube.com' ||
          host == 'm.youtube.com' ||
          host == 'music.youtube.com') {
        if (uri.path == '/watch' || uri.path == '/watch/') {
          videoId = uri.queryParameters['v'];
        } else if (uri.pathSegments.length >= 2 &&
            (uri.pathSegments.first == 'shorts' ||
                uri.pathSegments.first == 'live' ||
                uri.pathSegments.first == 'embed')) {
          videoId = uri.pathSegments[1];
        }
      }

      if (videoId != null && _videoIdRegex.hasMatch(videoId)) {
        final t = uri.queryParameters['t'];
        final buffer = StringBuffer('youtube://play?v=$videoId');
        if (t != null && t.isNotEmpty && RegExp(r'^[0-9hms]+$').hasMatch(t)) {
          buffer.write('&t=$t');
        }
        return buffer.toString();
      }
    }
    return null;
  }
}
