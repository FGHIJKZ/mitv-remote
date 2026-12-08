class SsdpDiscoveryInfo {
  const SsdpDiscoveryInfo({
    required this.ip,
    this.location,
    this.server,
    this.st,
  });

  final String ip;
  final String? location;
  final String? server;
  final String? st;
}

class DialDeviceInfo {
  const DialDeviceInfo({
    this.friendlyName,
    this.manufacturer,
    this.modelName,
  });

  final String? friendlyName;
  final String? manufacturer;
  final String? modelName;
}

class TvDevice {
  const TvDevice({
    required this.ip,
    required this.name,
    this.manufacturer,
    this.model,
    this.supportsAndroidTvRemote = true,
    this.isLikelyTv = true,
  });

  final String ip;
  final String name;
  final String? manufacturer;
  final String? model;
  final bool supportsAndroidTvRemote;
  final bool isLikelyTv;

  String get displayName {
    final brand = [manufacturer, model].where((e) => e != null && e.trim().isNotEmpty).join(' ');
    if (brand.isEmpty) return name;
    if (name == ip) return brand;
    return '$name ($brand)';
  }

  Map<String, dynamic> toJson() => {
        'ip': ip,
        'name': name,
        'manufacturer': manufacturer,
        'model': model,
        'supportsAndroidTvRemote': supportsAndroidTvRemote,
      };

  factory TvDevice.fromJson(Map<String, dynamic> json) => TvDevice(
        ip: json['ip'] as String,
        name: (json['name'] as String?) ?? (json['ip'] as String),
        manufacturer: json['manufacturer'] as String?,
        model: json['model'] as String?,
        supportsAndroidTvRemote: (json['supportsAndroidTvRemote'] as bool?) ?? true,
      );
}

SsdpDiscoveryInfo parseSsdpResponse(String raw, String sourceIp) {
  String? location;
  String? server;
  String? st;

  for (final line in raw.split(RegExp(r'\r?\n'))) {
    final idx = line.indexOf(':');
    if (idx <= 0) continue;
    final key = line.substring(0, idx).trim().toUpperCase();
    final value = line.substring(idx + 1).trim();
    switch (key) {
      case 'LOCATION':
        location = value;
      case 'SERVER':
        server = value;
      case 'ST':
        st = value;
    }
  }
  return SsdpDiscoveryInfo(ip: sourceIp, location: location, server: server, st: st);
}

String? _extractXmlTag(String xml, String tag) {
  final m = RegExp('<$tag>(.*?)</$tag>', caseSensitive: false, dotAll: true).firstMatch(xml);
  final value = m?.group(1)?.trim();
  return (value == null || value.isEmpty) ? null : value;
}

DialDeviceInfo parseDialDeviceXml(String xml) {
  return DialDeviceInfo(
    friendlyName: _extractXmlTag(xml, 'friendlyName'),
    manufacturer: _extractXmlTag(xml, 'manufacturer'),
    modelName: _extractXmlTag(xml, 'modelName'),
  );
}

List<TvDevice> mergeDiscoveredDevices(List<TvDevice> devices) {
  final byIp = <String, TvDevice>{};
  for (final d in devices) {
    if (!d.isLikelyTv) continue;
    final prev = byIp[d.ip];
    if (prev == null) {
      byIp[d.ip] = d;
      continue;
    }
    byIp[d.ip] = TvDevice(
      ip: d.ip,
      name: (d.name != d.ip && d.name.isNotEmpty) ? d.name : prev.name,
      manufacturer: d.manufacturer ?? prev.manufacturer,
      model: d.model ?? prev.model,
      supportsAndroidTvRemote: d.supportsAndroidTvRemote || prev.supportsAndroidTvRemote,
    );
  }
  return byIp.values.toList()..sort((a, b) => a.displayName.compareTo(b.displayName));
}
