import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/protocol/remote_codec_v4.dart';
import 'package:tv_remote_app/services/update_checker_v8.dart';
import 'package:tv_remote_app/state/remote_controller_v8.dart';

class _MockTransportV8 implements TvTransportV8 {
  final List<int> sentKeys = [];
  final List<String> sentTexts = [];
  final List<String> launchedAppLinks = [];
  final List<String> downloadedApks = [];
  final StreamController<TvSocketEventV8> events = StreamController.broadcast();
  final StreamController<double> progressCtrl = StreamController.broadcast();
  String? nextSpeechResult;
  String nextDownloadResult = 'INSTALLING';

  @override
  Stream<TvSocketEventV8> get socketEvents => events.stream;

  @override
  Stream<double> get updateDownloadProgressStream => progressCtrl.stream;

  @override
  Future<String> downloadAndInstallApk(String url) async {
    downloadedApks.add(url);
    progressCtrl.add(0.5);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    progressCtrl.add(1.0);
    return nextDownloadResult;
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
          TvSocketEventV8(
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
    if (root.containsKey(90)) {
      launchedAppLinks.add(readProtoFields(root[90]!.single.bytes!)[1]!.single.asString());
    }
  }

  @override
  Future<void> closeSocket(String channelId) async {}

  @override
  Future<TlsCertParamsV8> getCertParams(String channelId) async => TlsCertParamsV8(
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

  test('Google Speech-to-Text handles Thai TV commands, app launch, and search text injection', () async {
    final transport = _MockTransportV8();
    final ctrl = RemoteControllerV8(
      transport: transport,
      updateChecker: UpdateCheckerV8(fetcher: (_) async => null),
    );
    await ctrl.init();
    const tv = TvDevice(ip: '192.168.1.52', name: 'MiTV');
    ctrl.pairedIps.add(tv.ip);
    await ctrl.connectRemote(tv);

    // 1. Volume up command in Thai
    transport.nextSpeechResult = 'เพิ่มเสียง';
    await ctrl.toggleVoiceSearch();
    expect(transport.sentKeys, containsAllInOrder([RemoteKeyCodeV4.volumeUp, RemoteKeyCodeV4.volumeUp]));

    // 2. Open app command in Thai
    transport.nextSpeechResult = 'เปิดยูทูป';
    await ctrl.toggleVoiceSearch();
    expect(transport.launchedAppLinks, contains('https://www.youtube.com'));

    // 3. Free-form Thai search phrase -> IME text + Enter
    transport.sentKeys.clear();
    transport.nextSpeechResult = 'โดราเอมอน';
    await ctrl.toggleVoiceSearch();
    expect(transport.sentTexts, equals(['โดราเอมอน']));
    expect(transport.sentKeys, contains(RemoteKeyCodeV4.enter));

    ctrl.dispose();
    transport.dispose();
  });

  test('downloadAndInstallUpdate downloads APK in-app with progress and handles install permission', () async {
    final transport = _MockTransportV8();
    final ctrl = RemoteControllerV8(
      transport: transport,
      updateChecker: UpdateCheckerV8(
        fetcher: (_) async =>
            '{"versionCode": 10, "versionName": "1.3.0", "notes": "ใหม่", "apkUrl": "https://example.com/v9.apk"}',
      ),
    );
    await ctrl.init();
    await ctrl.checkForUpdates();
    expect(ctrl.availableUpdate, isNotNull);

    await ctrl.downloadAndInstallUpdate();
    expect(transport.downloadedApks, equals(['https://example.com/v9.apk']));
    expect(ctrl.isDownloadingUpdate, isFalse);
    expect(ctrl.updateDownloadProgress, 1.0);
    expect(ctrl.updateDownloadError, isNull);

    transport.nextDownloadResult = 'NEED_PERMISSION';
    await ctrl.downloadAndInstallUpdate();
    expect(ctrl.updateDownloadError, contains('ติดตั้งแอปที่ไม่รู้จัก'));

    ctrl.dispose();
    transport.dispose();
  });
}
