import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/models/app_shortcut_v2.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/protocol/remote_codec_v2.dart';
import 'package:tv_remote_app/state/remote_controller_v2.dart';

class MockTvTransportV2 implements TvTransportV2 {
  final List<int> sentKeyCodes = [];
  final List<String> sentTexts = [];
  final List<String> launchedLinks = [];
  final StreamController<TvSocketEventV2> events = StreamController.broadcast();
  int connectCalls = 0;
  bool failConnect = false;

  @override
  Stream<TvSocketEventV2> get socketEvents => events.stream;

  @override
  Future<List<TvDevice>> scanWifiTvs() async => const [
        TvDevice(ip: '192.168.1.52', name: 'TV', manufacturer: 'Xiaomi', model: 'MiTV-MOOQ1'),
      ];

  @override
  Future<bool> hasIrEmitter() async => true;

  @override
  Future<void> transmitIr(IrPattern pattern) async {}

  @override
  Future<void> connectSocket(String channelId, String host, int port) async {
    connectCalls++;
    if (failConnect) throw Exception('Connection refused');
    if (channelId == 'remote') {
      scheduleMicrotask(() {
        final start = frameMessage(
          (ProtoWriter()..writeMessage(40, ProtoWriter()..writeBool(1, true))).toBytes(),
        );
        events.add(TvSocketEventV2(channelId: 'remote', type: 'data', bytes: start));
      });
    }
  }

  @override
  Future<void> sendBytes(String channelId, Uint8List bytes) async {
    var offset = 0;
    while (offset < bytes.length && (bytes[offset] & 0x80) != 0) {
      offset++;
    }
    offset++;
    if (offset >= bytes.length) return;
    final payload = Uint8List.sublistView(bytes, offset);
    final root = readProtoFields(payload);
    if (root.containsKey(10)) {
      sentKeyCodes.add(readProtoFields(root[10]!.single.bytes!)[1]!.single.asInt());
    }
    if (root.containsKey(90)) {
      launchedLinks.add(readProtoFields(root[90]!.single.bytes!)[1]!.single.asString());
    }
    if (root.containsKey(21)) {
      final batch = readProtoFields(root[21]!.single.bytes!);
      final edit = readProtoFields(batch[3]!.single.bytes!);
      final obj = readProtoFields(edit[2]!.single.bytes!);
      sentTexts.add(obj[3]!.single.asString());
    }
  }

  @override
  Future<void> closeSocket(String channelId) async {}

  @override
  Future<TlsCertParamsV2> getCertParams(String channelId) async => TlsCertParamsV2(
        clientModulus: Uint8List.fromList([1]),
        clientExponent: Uint8List.fromList([1]),
        serverModulus: Uint8List.fromList([1]),
        serverExponent: Uint8List.fromList([1]),
      );

  void dispose() => events.close();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('auto-reconnects with Thai notice when remote socket drops unexpectedly', () async {
    final transport = MockTvTransportV2();
    final ctrl = RemoteControllerV2(
      transport: transport,
      reconnectBaseDelay: const Duration(milliseconds: 50),
    );
    await ctrl.init();
    const tv = TvDevice(ip: '192.168.1.52', name: 'TV', manufacturer: 'Xiaomi', model: 'MiTV-MOOQ1');
    ctrl.pairedIps.add(tv.ip);
    await ctrl.connectRemote(tv);
    expect(ctrl.status, equals(ConnectionStatusV2.connected));
    expect(ctrl.isTvOn, isTrue);

    // Simulate unexpected drop
    transport.events.add(const TvSocketEventV2(channelId: 'remote', type: 'closed'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(ctrl.status, anyOf(ConnectionStatusV2.offline, ConnectionStatusV2.connecting));
    expect(ctrl.thaiStatusNotice, contains('หลุด'));

    // Wait for auto-reconnect
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(transport.connectCalls, greaterThanOrEqualTo(2));
    expect(ctrl.status, equals(ConnectionStatusV2.connected));

    ctrl.dispose();
    transport.dispose();
  });

  test('sends Thai text, backspace (KEYCODE_DEL=67), Enter (KEYCODE_ENTER=66), and launches Play Store / SEEMOVIEthai', () async {
    final transport = MockTvTransportV2();
    final ctrl = RemoteControllerV2(transport: transport);
    await ctrl.init();
    const tv = TvDevice(ip: '192.168.1.52', name: 'TV');
    ctrl.pairedIps.add(tv.ip);
    await ctrl.connectRemote(tv);

    await ctrl.sendText('หนังไทย');
    await ctrl.sendBackspace();
    await ctrl.sendEnter();
    expect(transport.sentTexts, equals(['หนังไทย']));
    expect(transport.sentKeyCodes, containsAllInOrder([RemoteKeyCodeV2.del, RemoteKeyCodeV2.enter]));

    // Play Store uses direct AppLink
    await ctrl.launchApp(AppShortcutV2.defaultFour()[3]);
    expect(transport.launchedLinks, contains('https://play.google.com/store'));

    // SEEMOVIEthai (slot 2) uses Home + Right x2 + OK
    transport.sentKeyCodes.clear();
    await ctrl.launchApp(AppShortcutV2.defaultFour()[2], stepDelay: Duration.zero);
    expect(
      transport.sentKeyCodes,
      equals([
        RemoteKeyCodeV2.home,
        RemoteKeyCodeV2.dpadRight,
        RemoteKeyCodeV2.dpadRight,
        RemoteKeyCodeV2.dpadCenter,
      ]),
    );

    ctrl.dispose();
    transport.dispose();
  });
}
