import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/protocol/remote_codec_v4.dart';
import 'package:tv_remote_app/services/update_checker_v7.dart';
import 'package:tv_remote_app/state/remote_controller_v7.dart';

class _MockTransportV7 implements TvTransportV7 {
  final List<(int, int)> sentKeyEvents = [];
  final List<int> sentVoiceBegins = [];
  final List<(int, Uint8List)> sentVoicePayloads = [];
  final List<int> sentVoiceEnds = [];
  final StreamController<TvSocketEventV7> events = StreamController.broadcast();
  final StreamController<Uint8List> voiceChunks = StreamController.broadcast();
  int connectCalls = 0;

  @override
  Stream<TvSocketEventV7> get socketEvents => events.stream;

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
    connectCalls++;
    if (channelId == 'remote') {
      scheduleMicrotask(() {
        events.add(
          TvSocketEventV7(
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
      final inject = readProtoFields(root[10]!.single.bytes!);
      final code = inject[1]!.single.asInt();
      final dir = inject.containsKey(2) ? inject[2]!.single.asInt() : RemoteDirectionV4.short;
      sentKeyEvents.add((code, dir));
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
  Future<TlsCertParamsV7> getCertParams(String channelId) async => TlsCertParamsV7(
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

  test('voice search sends KEYCODE_SEARCH START_LONG->END_LONG, streams >=8KB chunks, and zero-pads flush', () async {
    final transport = _MockTransportV7();
    final ctrl = RemoteControllerV7(
      transport: transport,
      updateChecker: UpdateCheckerV7(fetcher: (_) async => null),
    );
    await ctrl.init();
    const tv = TvDevice(ip: '192.168.1.52', name: 'MiTV');
    ctrl.pairedIps.add(tv.ip);
    await ctrl.connectRemote(tv);

    await ctrl.toggleVoiceSearch(keyHoldDuration: Duration.zero);
    expect(ctrl.isVoiceListening, isTrue);
    expect(
      transport.sentKeyEvents,
      containsAllInOrder([
        (RemoteKeyCodeV4.search, RemoteDirectionV4.startLong),
        (RemoteKeyCodeV4.search, RemoteDirectionV4.endLong),
      ]),
    );

    // Early audio buffered before TV responds RemoteVoiceBegin
    transport.voiceChunks.add(Uint8List.fromList(List.filled(4096, 3)));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(transport.sentVoicePayloads, isEmpty);

    // TV sends RemoteVoiceBegin(sessionId: 1)
    transport.events.add(
      TvSocketEventV7(
        channelId: 'remote',
        type: 'data',
        bytes: frameMessage(RemoteCodecV4.encodeVoiceBegin(1)),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(transport.sentVoiceBegins, equals([1]));

    // Next 5000 bytes -> >= 8192 flushed immediately
    transport.voiceChunks.add(Uint8List.fromList(List.filled(5000, 4)));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(transport.sentVoicePayloads.length, 1);
    expect(transport.sentVoicePayloads.first.$2.length, greaterThanOrEqualTo(8192));

    // Stop with trailing 1000 bytes -> zero-padded to 8192 + RemoteVoiceEnd(1)
    transport.voiceChunks.add(Uint8List.fromList(List.filled(1000, 2)));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await ctrl.toggleVoiceSearch();
    expect(ctrl.isVoiceListening, isFalse);
    expect(transport.sentVoicePayloads.last.$2.length, equals(8192));
    expect(transport.sentVoiceEnds, equals([1]));

    ctrl.dispose();
    transport.dispose();
  });

  test('onAppResumed reconnects immediately when paired TV went offline', () async {
    final transport = _MockTransportV7();
    final ctrl = RemoteControllerV7(
      transport: transport,
      updateChecker: UpdateCheckerV7(fetcher: (_) async => null),
      reconnectBaseDelay: const Duration(seconds: 60),
    );
    await ctrl.init();
    const tv = TvDevice(ip: '192.168.1.52', name: 'MiTV');
    ctrl.pairedIps.add(tv.ip);
    await ctrl.connectRemote(tv);
    expect(ctrl.status, ConnectionStatusV7.connected);

    // Simulate socket closed while phone slept
    transport.events.add(const TvSocketEventV7(channelId: 'remote', type: 'closed'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(ctrl.status, ConnectionStatusV7.offline);

    final before = transport.connectCalls;
    ctrl.onAppResumed();
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(transport.connectCalls, greaterThan(before));
    expect(ctrl.status, ConnectionStatusV7.connected);

    ctrl.dispose();
    transport.dispose();
  });
}
