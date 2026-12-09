import 'dart:io';
import 'dart:typed_data';

abstract final class WolSenderV10 {
  static String? normalizeMac(String raw) {
    final clean = raw.trim().replaceAll(RegExp(r'[^0-9a-fA-F]'), '').toUpperCase();
    if (clean.length != 12) return null;
    final parts = <String>[];
    for (var i = 0; i < 12; i += 2) {
      parts.add(clean.substring(i, i + 2));
    }
    return parts.join(':');
  }

  static Uint8List? buildMagicPacket(String mac) {
    final normalized = normalizeMac(mac);
    if (normalized == null) return null;
    final macBytes = normalized
        .split(':')
        .map((hex) => int.parse(hex, radix: 16))
        .toList(growable: false);
    final packet = Uint8List(6 + 16 * 6);
    for (var i = 0; i < 6; i++) {
      packet[i] = 0xFF;
    }
    for (var rep = 0; rep < 16; rep++) {
      final offset = 6 + rep * 6;
      for (var j = 0; j < 6; j++) {
        packet[offset + j] = macBytes[j];
      }
    }
    return packet;
  }

  static Future<bool> send(String mac, {String? tvIp}) async {
    final packet = buildMagicPacket(mac);
    if (packet == null) return false;
    RawDatagramSocket? socket;
    try {
      socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      socket.broadcastEnabled = true;

      final targets = <InternetAddress>[
        InternetAddress('255.255.255.255'),
      ];
      if (tvIp != null && tvIp.isNotEmpty) {
        final segs = tvIp.split('.');
        if (segs.length == 4) {
          final subnetBcast = InternetAddress.tryParse('${segs[0]}.${segs[1]}.${segs[2]}.255');
          if (subnetBcast != null) targets.add(subnetBcast);
        }
      }

      for (final target in targets) {
        socket.send(packet, target, 9);
        socket.send(packet, target, 7);
      }
      return true;
    } catch (_) {
      return false;
    } finally {
      socket?.close();
    }
  }
}
