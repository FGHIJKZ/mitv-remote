import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/protocol/remote_codec_v4.dart';
import 'package:tv_remote_app/services/update_checker_v6.dart';
import 'package:tv_remote_app/state/remote_controller_v6.dart';

class _MockTransportV6 implements TvTransportV6 {
  final List<int> sentKeyCodes = [];
  final List<int> sentVoiceBegins = [];
  final List<(int, Uint8List)> sentVoicePayloads = [];
  final List<int> sentVoiceEnds = [];
  final StreamController<TvSocketEventV6> events = StreamController.broadcast();
  final StreamController<Uint8List> voiceChunks = StreamController.broadcast();

  @override
  Stream<TvSocketEventV6> get socketEvents => events.stream;

  @override
  Stream<Uint8List> get voiceAudioChunks => voiceChunks.stream;

  @override
  Future<bool> startVoiceCapture() async => true;

  @override
  Future<void> stopVoiceCapture() async {}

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
          TvSocketEventV6(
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
  Future<TlsCertParamsV6> getCertParams(String channelId) async => TlsCertParamsV6(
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

  test('voice search buffers early audio, sends >=8KB chunks after RemoteVoiceBegin, and zero-pads final flush', () async {
    final transport = _MockTransportV6();
    final ctrl = RemoteControllerV6(
      transport: transport,
      updateChecker: UpdateCheckerV6(fetcher: (_) async => null),
    );
    await ctrl.init();
    const tv = TvDevice(ip: '192.168.1.52', name: 'TV');
    ctrl.pairedIps.add(tv.ip);
    await ctrl.connectRemote(tv);

    await ctrl.toggleVoiceSearch();
    expect(ctrl.isVoiceListening, isTrue);

    // Early audio arrives before TV replies RemoteVoiceBegin (4096 bytes)
    transport.voiceChunks.add(Uint8List.fromList(List.filled(4096, 7)));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(transport.sentVoicePayloads, isEmpty);

    // TV sends RemoteVoiceBegin(sessionId: 11)
    transport.events.add(
      TvSocketEventV6(
        channelId: 'remote',
        type: 'data',
        bytes: frameMessage(RemoteCodecV4.encodeVoiceBegin(11)),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(transport.sentVoiceBegins, equals([11]));
    // Still only 4096 bytes buffered (< 8192 min), so not sent yet
    expect(transport.sentVoicePayloads, isEmpty);

    // Another 5000 bytes arrive -> total 9096 >= 8192 -> flushes 8192+ chunk immediately
    transport.voiceChunks.add(Uint8List.fromList(List.filled(5000, 9)));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(transport.sentVoicePayloads.length, 1);
    expect(transport.sentVoicePayloads.first.$1, 11);
    expect(transport.sentVoicePayloads.first.$2.length, greaterThanOrEqualTo(8192));

    // Add 1000 trailing bytes and stop -> must zero-pad tail to 8192 before RemoteVoiceEnd
    transport.voiceChunks.add(Uint8List.fromList(List.filled(1000, 5)));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await ctrl.toggleVoiceSearch();

    expect(ctrl.isVoiceListening, isFalse);
    expect(transport.sentVoicePayloads.length, 2);
    expect(transport.sentVoicePayloads.last.$2.length, equals(8192));
    expect(transport.sentVoiceEnds, equals([11]));

    ctrl.dispose();
    transport.dispose();
  });
}
