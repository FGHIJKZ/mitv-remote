import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';

void main() {
  group('SSDP and DIAL XML parsing', () {
    test('parses SSDP LOCATION and SERVER headers', () {
      const raw = 'HTTP/1.1 200 OK\r\n'
          'LOCATION: http://192.168.1.52:8008/ssdp/device-desc.xml\r\n'
          'SERVER: Linux/4.19.79+, UPnP/1.0, Chromecast/1.6.18\r\n'
          'ST: upnp:rootdevice\r\n\r\n';
      final parsed = parseSsdpResponse(raw, '192.168.1.52');
      expect(parsed.ip, equals('192.168.1.52'));
      expect(parsed.location, equals('http://192.168.1.52:8008/ssdp/device-desc.xml'));
      expect(parsed.server, contains('Chromecast'));
    });

    test('extracts friendlyName, manufacturer, and modelName from DIAL XML', () {
      const xml = '''<?xml version="1.0"?>
<root xmlns="urn:schemas-upnp-org:device-1-0">
  <device>
    <friendlyName>TV</friendlyName>
    <manufacturer>Xiaomi</manufacturer>
    <modelName>MiTV-MOOQ1</modelName>
  </device>
</root>''';
      final info = parseDialDeviceXml(xml);
      expect(info.friendlyName, equals('TV'));
      expect(info.manufacturer, equals('Xiaomi'));
      expect(info.modelName, equals('MiTV-MOOQ1'));
    });

    test('merges duplicate TVs by IP keeping richer metadata', () {
      final merged = mergeDiscoveredDevices([
        const TvDevice(ip: '192.168.1.52', name: '192.168.1.52'),
        const TvDevice(
          ip: '192.168.1.52',
          name: 'TV',
          manufacturer: 'Xiaomi',
          model: 'MiTV-MOOQ1',
          supportsAndroidTvRemote: true,
        ),
        const TvDevice(ip: '192.168.1.1', name: 'Router', isLikelyTv: false),
      ]);
      expect(merged.length, equals(1));
      expect(merged.single.displayName, equals('TV (Xiaomi MiTV-MOOQ1)'));
    });
  });

  group('IrPatterns Xiaomi TV table', () {
    test('provides 38kHz valid even-length microsecond pulse arrays for core keys', () {
      for (final action in [
        IrAction.power,
        IrAction.volumeUp,
        IrAction.volumeDown,
        IrAction.dpadUp,
        IrAction.dpadDown,
        IrAction.dpadLeft,
        IrAction.dpadRight,
        IrAction.ok,
        IrAction.back,
        IrAction.home,
        IrAction.menu,
      ]) {
        final pattern = IrPatterns.xiaomiTv(action);
        expect(pattern.frequencyHz, equals(38000));
        expect(pattern.timingsUs.length, greaterThanOrEqualTo(24));
        expect(pattern.timingsUs.every((v) => v > 0), isTrue);
      }
    });
  });
}
