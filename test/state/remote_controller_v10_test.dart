import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/protocol/remote_codec_v4.dart';
import 'package:tv_remote_app/services/update_checker_v10.dart';
import 'package:tv_remote_app/state/remote_controller_v10.dart';

class _MockTransportV10 implements TvTransportV10 {
  final List<int> sentKeys = [];
  final List<String> sentWolMacs = [];
  final List<bool> interceptChanges = [];
  final StreamController<TvSocketEventV10> events = StreamController.broadcast();
  final StreamController<double> progressCtrl = StreamController.broadcast();
  final StreamController<String> hwKeysCtrl = StreamController.broadcast();

  @override
  Stream<TvSocketEventV10> get socketEvents => events.stream;

  @override
  Stream<double> get updateDownloadProgressStream => progressCtrl.stream;

  @override
  Stream<String> get hardwareKeyEvents => hwKeysCtrl.stream;

  @override
  Future<void> setInterceptVolumeKeys(bool enabled) async => interceptChanges.add(enabled);

  @override
  Future<bool> sendWakeOnLan(String mac, {String? tvIp}) async {
    sentWolMacs.add(mac);
    return true;
  }

  @override
  Future<String> downloadAndInstallApk(String url) async => 'INSTALLING';

  @override
  Future<String?> recognizeSpeech({String prompt = ''}) async => null;

  @override
  Future<List<TvDevice>> scanWifiTvs() async => const [];

  @override
  Future<bool> hasIrEmitter() async => true;

  @override
  Future<void> transmitIr(IrPattern pattern) async {}

  @override
  Future<void> openUrl(String url) async {}

  @override
  Future<void> connectSocket(String channelId, String host, int port) async {
    if (channelId == 'remote') {
      scheduleMicrotask(() {
        events.add(
          TvSocketEventV10(
            channelId: 'remote',
            type: 'data',
            bytes: frameMessage(
              (ProtoWriter()..writeMessage(40, ProtoWriter()..writeBool(1, true))).toBytes(),
            ),
          ),
        );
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
    final root = readProtoFields(Uint8List.sublistView(bytes, offset));
    if (root.containsKey(10)) {
      sentKeys.add(readProtoFields(root[10]!.single.bytes!)[1]!.single.asInt());
    }
  }

  @override
  Future<void> closeSocket(String channelId) async {}

  @override
  Future<TlsCertParamsV10> getCertParams(String channelId) async => TlsCertParamsV10(
        clientModulus: Uint8List.fromList([1]),
        clientExponent: Uint8List.fromList([1]),
        serverModulus: Uint8List.fromList([1]),
        serverExponent: Uint8List.fromList([1]),
      );

  void dispose() {
    events.close();
    progressCtrl.close();
    hwKeysCtrl.close();
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('hardware volume keys control TV volume and respect toggle, and Power triggers WoL when offline', () async {
    final transport = _MockTransportV10();
    final ctrl = RemoteControllerV10(
      transport: transport,
      updateChecker: UpdateCheckerV10(fetcher: (_) async => null),
    );
    await ctrl.init();
    const tv = TvDevice(ip: '192.168.1.52', name: 'MiTV');
    ctrl.pairedIps.add(tv.ip);
    await ctrl.connectRemote(tv);

    // Hardware volume up/down events
    transport.hwKeysCtrl.add('volumeUp');
    transport.hwKeysCtrl.add('volumeDown');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(transport.sentKeys, containsAllInOrder([RemoteKeyCodeV4.volumeUp, RemoteKeyCodeV4.volumeDown]));

    // Disable hardware volume keys -> ignores subsequent hardware events
    transport.sentKeys.clear();
    await ctrl.setHardwareVolumeEnabled(false);
    expect(transport.interceptChanges.last, isFalse);
    transport.hwKeysCtrl.add('volumeUp');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(transport.sentKeys, isEmpty);

    // Wake-on-LAN sends magic packet when TV is off and Power is pressed
    await ctrl.saveMacAddress('10-2d-41-73-29-e5');
    expect(ctrl.savedMacAddress, '10:2D:41:73:29:E5');
    ctrl.isTvOn = false;
    await ctrl.sendKey(RemoteKeyCodeV4.power, irFallback: IrAction.power);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(transport.sentWolMacs, contains('10:2D:41:73:29:E5'));

    ctrl.dispose();
    transport.dispose();
  });
}
