import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/protocol/remote_codec_v2.dart';
import 'package:tv_remote_app/services/update_checker_v3.dart';
import 'package:tv_remote_app/state/remote_controller_v3.dart';

class MockTransportV3 implements TvTransportV3 {
  final List<int> sentKeyCodes = [];
  final List<int> sentVoiceBegins = [];
  final List<(int, Uint8List)> sentVoicePayloads = [];
  final List<int> sentVoiceEnds = [];
  final StreamController<TvSocketEventV3> events = StreamController.broadcast();
  final StreamController<Uint8List> voiceChunks = StreamController.broadcast();
  bool tvIsOnNext = true;
  bool failConnect = false;
  bool allowMic = true;
  int voiceStartCalls = 0;
  int voiceStopCalls = 0;
  int connectCalls = 0;

  @override
  Stream<TvSocketEventV3> get socketEvents => events.stream;

  @override
  Stream<Uint8List> get voiceAudioChunks => voiceChunks.stream;

  @override
  Future<bool> startVoiceCapture() async {
    voiceStartCalls++;
    return allowMic;
  }

  @override
  Future<void> stopVoiceCapture() async {
    voiceStopCalls++;
  }

  @override
  Future<List<TvDevice>> scanWifiTvs() async => const [
        TvDevice(ip: '192.168.1.52', name: 'TV', manufacturer: 'Xiaomi', model: 'MiTV-MOOQ1'),
      ];

  @override
  Future<bool> hasIrEmitter() async => true;

  @override
  Future<void> transmitIr(IrPattern pattern) async {}

  @override
  Future<void> openUrl(String url) async {}

  @override
  Future<void> connectSocket(String channelId, String host, int port) async {
    connectCalls++;
    if (failConnect) throw Exception('Connection refused');
    if (channelId == 'remote') {
      scheduleMicrotask(() {
        events.add(
          TvSocketEventV3(
            channelId: 'remote',
            type: 'data',
            bytes: frameMessage(
              (ProtoWriter()..writeMessage(40, ProtoWriter()..writeBool(1, tvIsOnNext))).toBytes(),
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
      sentKeyCodes.add(readProtoFields(root[10]!.single.bytes!)[1]!.single.asInt());
    }
    if (root.containsKey(30)) {
      sentVoiceBegins.add(readProtoFields(root[30]!.single.bytes!)[1]!.single.asInt());
    }
    if (root.containsKey(31)) {
      final p = readProtoFields(root[31]!.single.bytes!);
      sentVoicePayloads.add((p[1]!.single.asInt(), p[2]!.single.bytes!));
    }
    if (root.containsKey(32)) {
      sentVoiceEnds.add(readProtoFields(root[32]!.single.bytes!)[1]!.single.asInt());
    }
  }

  @override
  Future<void> closeSocket(String channelId) async {}

  @override
  Future<TlsCertParamsV3> getCertParams(String channelId) async => TlsCertParamsV3(
        clientModulus: Uint8List.fromList([1]),
        clientExponent: Uint8List.fromList([1]),
        serverModulus: Uint8List.fromList([1]),
        serverExponent: Uint8List.fromList([1]),
      );

  void dispose() {
    events.close();
    voiceChunks.close();
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('shows ออนไลน์ only when connected & TV on, switches to ทีวีปิดอยู่ + IR when off, and back to Wi-Fi when TV turns on', () async {
    final transport = MockTransportV3();
    final ctrl = RemoteControllerV3(
      transport: transport,
      updateChecker: UpdateCheckerV3(fetcher: (_) async => null),
      reconnectBaseDelay: const Duration(milliseconds: 40),
      watchdogTimeout: const Duration(seconds: 10),
    );
    await ctrl.init();

    const tv = TvDevice(ip: '192.168.1.52', name: 'TV', manufacturer: 'Xiaomi', model: 'MiTV-MOOQ1');
    ctrl.pairedIps.add(tv.ip);
    await ctrl.connectRemote(tv);

    expect(ctrl.connectionBadgeThai, equals('ออนไลน์'));
    expect(ctrl.controlMode, equals(ControlModeV3.wifi));

    // TV sends RemoteStart(started: false) -> TV is off!
    transport.events.add(
      TvSocketEventV3(
        channelId: 'remote',
        type: 'data',
        bytes: frameMessage(
          (ProtoWriter()..writeMessage(40, ProtoWriter()..writeBool(1, false))).toBytes(),
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(ctrl.isTvOn, isFalse);
    expect(ctrl.connectionBadgeThai, equals('ทีวีปิดอยู่'));
    expect(ctrl.controlMode, equals(ControlModeV3.ir));

    // TV turns back on -> RemoteStart(started: true) -> auto switches back to Wi-Fi!
    transport.events.add(
      TvSocketEventV3(
        channelId: 'remote',
        type: 'data',
        bytes: frameMessage(
          (ProtoWriter()..writeMessage(40, ProtoWriter()..writeBool(1, true))).toBytes(),
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(ctrl.isTvOn, isTrue);
    expect(ctrl.connectionBadgeThai, equals('ออนไลน์'));
    expect(ctrl.controlMode, equals(ControlModeV3.wifi));

    ctrl.dispose();
    transport.dispose();
  });

  test('respects manual IR toggle while TV is on without forcing back to Wi-Fi', () async {
    final transport = MockTransportV3();
    final ctrl = RemoteControllerV3(
      transport: transport,
      updateChecker: UpdateCheckerV3(fetcher: (_) async => null),
      watchdogTimeout: const Duration(seconds: 10),
    );
    await ctrl.init();

    const tv = TvDevice(ip: '192.168.1.52', name: 'TV');
    ctrl.pairedIps.add(tv.ip);
    await ctrl.connectRemote(tv);
    expect(ctrl.controlMode, equals(ControlModeV3.wifi));

    // User manually toggles to IR while TV is online
    ctrl.setControlMode(ControlModeV3.ir);
    expect(ctrl.controlMode, equals(ControlModeV3.ir));

    // Another ping/start(true) arrives -> must NOT override user's manual IR choice
    transport.events.add(
      TvSocketEventV3(
        channelId: 'remote',
        type: 'data',
        bytes: frameMessage(
          (ProtoWriter()..writeMessage(40, ProtoWriter()..writeBool(1, true))).toBytes(),
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(ctrl.controlMode, equals(ControlModeV3.ir));

    ctrl.dispose();
    transport.dispose();
  });

  test('watchdog marks offline and switches to IR when TV silently stops sending pings', () async {
    final transport = MockTransportV3();
    final ctrl = RemoteControllerV3(
      transport: transport,
      updateChecker: UpdateCheckerV3(fetcher: (_) async => null),
      reconnectBaseDelay: const Duration(seconds: 5),
      watchdogTimeout: const Duration(milliseconds: 80),
    );
    await ctrl.init();

    const tv = TvDevice(ip: '192.168.1.52', name: 'TV');
    ctrl.pairedIps.add(tv.ip);
    await ctrl.connectRemote(tv);
    expect(ctrl.connectionBadgeThai, equals('ออนไลน์'));

    await Future<void>.delayed(const Duration(milliseconds: 140));
    expect(ctrl.status, equals(ConnectionStatusV3.offline));
    expect(ctrl.connectionBadgeThai, equals('ออฟไลน์'));
    expect(ctrl.controlMode, equals(ControlModeV3.ir));

    ctrl.dispose();
    transport.dispose();
  });

  test('openTvSettings sends Home -> Up -> Right x2 -> OK macro', () async {
    final transport = MockTransportV3();
    final ctrl = RemoteControllerV3(
      transport: transport,
      updateChecker: UpdateCheckerV3(fetcher: (_) async => null),
    );
    await ctrl.init();
    const tv = TvDevice(ip: '192.168.1.52', name: 'TV');
    ctrl.pairedIps.add(tv.ip);
    await ctrl.connectRemote(tv);

    await ctrl.openTvSettings(stepDelay: Duration.zero);
    expect(
      transport.sentKeyCodes,
      equals([
        RemoteKeyCodeV2.home,
        RemoteKeyCodeV2.dpadUp,
        RemoteKeyCodeV2.dpadRight,
        RemoteKeyCodeV2.dpadRight,
        RemoteKeyCodeV2.dpadCenter,
      ]),
    );

    ctrl.dispose();
    transport.dispose();
  });

  test('voice search streams phone PCM audio via RemoteVoiceBegin/Payload/End and stops cleanly', () async {
    final transport = MockTransportV3();
    final ctrl = RemoteControllerV3(
      transport: transport,
      updateChecker: UpdateCheckerV3(fetcher: (_) async => null),
    );
    await ctrl.init();
    const tv = TvDevice(ip: '192.168.1.52', name: 'TV');
    ctrl.pairedIps.add(tv.ip);
    await ctrl.connectRemote(tv);

    await ctrl.toggleVoiceSearch();
    expect(ctrl.isVoiceListening, isTrue);
    expect(transport.voiceStartCalls, 1);
    expect(transport.sentKeyCodes, contains(RemoteKeyCodeV2.search));

    // TV replies RemoteVoiceBegin(sessionId: 7)
    transport.events.add(
      TvSocketEventV3(
        channelId: 'remote',
        type: 'data',
        bytes: frameMessage(RemoteCodecV2.encodeVoiceBegin(7)),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(transport.sentVoiceBegins, equals([7]));

    // Phone mic streams a PCM chunk
    final pcm = Uint8List.fromList([1, 2, 3, 4]);
    transport.voiceChunks.add(pcm);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(transport.sentVoicePayloads.length, 1);
    expect(transport.sentVoicePayloads.first.$1, 7);
    expect(transport.sentVoicePayloads.first.$2, equals(pcm));

    // User taps again to stop
    await ctrl.toggleVoiceSearch();
    expect(ctrl.isVoiceListening, isFalse);
    expect(transport.voiceStopCalls, 1);
    expect(transport.sentVoiceEnds, equals([7]));

    ctrl.dispose();
    transport.dispose();
  });

  test('voice search shows Thai error when microphone permission denied', () async {
    final transport = MockTransportV3()..allowMic = false;
    final ctrl = RemoteControllerV3(
      transport: transport,
      updateChecker: UpdateCheckerV3(fetcher: (_) async => null),
    );
    await ctrl.init();
    const tv = TvDevice(ip: '192.168.1.52', name: 'TV');
    ctrl.pairedIps.add(tv.ip);
    await ctrl.connectRemote(tv);

    await ctrl.toggleVoiceSearch();
    expect(ctrl.isVoiceListening, isFalse);
    expect(ctrl.errorMessage, contains('ไมโครโฟน'));

    ctrl.dispose();
    transport.dispose();
  });
}
