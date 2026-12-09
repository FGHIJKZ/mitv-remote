import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/protocol/remote_codec_v4.dart';
import 'package:tv_remote_app/services/update_checker_v11.dart';
import 'package:tv_remote_app/state/remote_controller_v11.dart';

class _MockTransportV11 implements TvTransportV11 {
  final List<int> sentKeys = [];
  final StreamController<TvSocketEventV11> events = StreamController.broadcast();
  final StreamController<double> progressCtrl = StreamController.broadcast();
  final StreamController<String> hwKeysCtrl = StreamController.broadcast();

  @override
  Stream<TvSocketEventV11> get socketEvents => events.stream;

  @override
  Stream<double> get updateDownloadProgressStream => progressCtrl.stream;

  @override
  Stream<String> get hardwareKeyEvents => hwKeysCtrl.stream;

  @override
  Future<void> setInterceptVolumeKeys(bool enabled) async {}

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
          TvSocketEventV11(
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
  Future<TlsCertParamsV11> getCertParams(String channelId) async => TlsCertParamsV11(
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

  test('Sleep Timer counts down custom duration, fires Power at 0, and supports cancel', () async {
    final transport = _MockTransportV11();
    final ctrl = RemoteControllerV11(
      transport: transport,
      updateChecker: UpdateCheckerV11(fetcher: (_) async => null),
    );
    await ctrl.init();
    const tv = TvDevice(ip: '192.168.1.52', name: 'MiTV');
    ctrl.pairedIps.add(tv.ip);
    await ctrl.connectRemote(tv);

    ctrl.startSleepTimer(const Duration(hours: 1, minutes: 20));
    expect(ctrl.sleepTimerFormatted, '01:20:00');
    ctrl.cancelSleepTimer();
    expect(ctrl.sleepTimerRemaining, isNull);

    ctrl.startSleepTimer(const Duration(seconds: 1));
    await Future<void>.delayed(const Duration(milliseconds: 1150));
    expect(ctrl.sleepTimerRemaining, isNull);
    expect(transport.sentKeys, contains(RemoteKeyCodeV4.power));

    ctrl.dispose();
    transport.dispose();
  });
}
