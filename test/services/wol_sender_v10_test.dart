import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/services/wol_sender_v10.dart';

void main() {
  test('WolSenderV10 normalizes MAC and builds 102-byte magic packet (6xFF + 16xMAC)', () {
    expect(WolSenderV10.normalizeMac('10-2d-41-73-29-e5'), '10:2D:41:73:29:E5');
    expect(WolSenderV10.normalizeMac('bad-mac'), isNull);

    final pkt = WolSenderV10.buildMagicPacket('10:2D:41:73:29:E5');
    expect(pkt, isNotNull);
    expect(pkt!.length, 102);
    for (var i = 0; i < 6; i++) {
      expect(pkt[i], 0xFF);
    }
    expect(pkt.sublist(6, 12), equals([0x10, 0x2D, 0x41, 0x73, 0x29, 0xE5]));
    expect(pkt.sublist(96, 102), equals([0x10, 0x2D, 0x41, 0x73, 0x29, 0xE5]));
  });
}
