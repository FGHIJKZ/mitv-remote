import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/protocol/remote_codec_v4.dart';
import 'package:tv_remote_app/services/update_checker_v9.dart';
import 'package:tv_remote_app/state/remote_controller_v9.dart';

class _MockTransportV9 implements TvTransportV9 {
  final List<int> sentKeys = [];
  final List<String> sentTexts = [];
  final List<String> downloadedApks = [];
  final StreamController<TvSocketEventV9> events = StreamController.broadcast();
  final StreamController<double> progressCtrl = StreamController.broadcast();
  String? nextSpeechResult;

  @override
  Stream<TvSocketEventV9> get socketEvents => events.stream;

  @override
  Stream<double> get updateDownloadProgressStream => progressCtrl.stream;

  @override
  Future<String> downloadAndInstallApk(String url) async {
    downloadedApks.add(url);
    progressCtrl.add(1.0);
    return 'INSTALLING';
  }

  @override
  Future<String?> recognizeSpeech({String prompt = ''}) async => nextSpeechResult;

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
          TvSocketEventV9(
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
    if (root.containsKey(21)) {
      final batch = readProtoFields(root[21]!.single.bytes!);
      final edit = readProtoFields(batch[3]!.single.bytes!);
      final imeObj = readProtoFields(edit[2]!.single.bytes!);
      sentTexts.add(imeObj[3]!.single.asString());
    }
  }

  @override
  Future<void> closeSocket(String channelId) async {}

  @override
  Future<TlsCertParamsV9> getCertParams(String channelId) async => TlsCertParamsV9(
        clientModulus: Uint8List.fromList([1]),
        clientExponent: Uint8List.fromList([1]),
        serverModulus: Uint8List.fromList([1]),
        serverExponent: Uint8List.fromList([1]),
      );

  void dispose() {
    events.close();
    progressCtrl.close();
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Google Speech-to-Text handles Thai TV commands and search text injection', () async {
    final transport = _MockTransportV9();
    final ctrl = RemoteControllerV9(
      transport: transport,
      updateChecker: UpdateCheckerV9(fetcher: (_) async => null),
    );
    await ctrl.init();
    const tv = TvDevice(ip: '192.168.1.52', name: 'MiTV');
    ctrl.pairedIps.add(tv.ip);
    await ctrl.connectRemote(tv);

    transport.nextSpeechResult = 'เพิ่มเสียง';
    await ctrl.toggleVoiceSearch();
    expect(transport.sentKeys, containsAllInOrder([RemoteKeyCodeV4.volumeUp, RemoteKeyCodeV4.volumeUp]));

    transport.sentKeys.clear();
    transport.nextSpeechResult = 'โดราเอมอน';
    await ctrl.toggleVoiceSearch();
    expect(transport.sentTexts, equals(['โดราเอมอน']));
    expect(transport.sentKeys, contains(RemoteKeyCodeV4.enter));

    ctrl.dispose();
    transport.dispose();
  });
}
