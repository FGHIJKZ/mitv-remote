import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/protocol/remote_codec_v4.dart';
import 'package:tv_remote_app/services/update_checker_v37.dart';
import 'package:tv_remote_app/state/remote_controller_v13.dart';
import 'package:tv_remote_app/theme/app_theme_v2.dart';

class _FakeTransportV16 implements TvTransportV13 {
  final StreamController<TvSocketEventV13> _events = StreamController.broadcast();
  final StreamController<double> _progress = StreamController.broadcast();
  final StreamController<String> _hwKeys = StreamController.broadcast();
  final StreamController<String> _shares = StreamController.broadcast();
  final StreamController<Map<String, dynamic>> _sleepEvents = StreamController.broadcast();

  final List<int> sentKeyCodes = [];
  final List<String> sentAppLinks = [];
  final List<(int imeCounter, int fieldCounter, String text)> sentImeEdits = [];
  final List<List<String>> adbLaunchedPackages = [];
  bool adbAvailable = false;
  int connectCount = 0;
  String? initialSharedText;

  @override
  bool get nativeHandlesPing => false;

  @override
  Stream<TvSocketEventV13> get socketEvents => _events.stream;

  @override
  Stream<double> get updateDownloadProgressStream => _progress.stream;

  @override
  Stream<String> get hardwareKeyEvents => _hwKeys.stream;

  @override
  Stream<String> get sharedTextEvents => _shares.stream;

  @override
  Stream<Map<String, dynamic>> get sleepTimerEvents => _sleepEvents.stream;

  @override
  Future<bool> startNativeSleepTimer(int seconds) async => false;

  @override
  Future<void> cancelNativeSleepTimer() async {}

  @override
  Future<int> getNativeSleepTimerRemaining() async => 0;

  @override
  Future<String?> getInitialSharedText() async {
    final v = initialSharedText;
    initialSharedText = null;
    return v;
  }

  @override
  Future<void> setInterceptVolumeKeys(bool enabled) async {}

  @override
  Future<String> downloadAndInstallApk(String url) async => 'STARTED';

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

  void emitRemoteFrame(Uint8List payload) {
    _events.add(TvSocketEventV13(channelId: 'remote', type: 'data', bytes: frameMessage(payload)));
  }

  @override
  Future<void> connectSocket(String channelId, String host, int port) async {
    if (channelId == 'remote') {
      connectCount++;
      final start = ProtoWriter()..writeVarint(1, 1);
      final msg = (ProtoWriter()..writeMessage(40, start)).toBytes();
      scheduleMicrotask(() => emitRemoteFrame(msg));
    }
  }

  @override
  Future<void> sendBytes(String channelId, Uint8List bytes) async {
    final splitter = FrameSplitter();
    for (final frame in splitter.addBytes(bytes)) {
      final fields = readProtoFields(frame);
      final keyMsg = fields[10]?.first.bytes;
      if (keyMsg != null) {
        final keyCode = readProtoFields(keyMsg)[1]?.first.varint;
        if (keyCode != null) sentKeyCodes.add(keyCode);
      }
      final batchMsg = fields[21]?.first.bytes;
      if (batchMsg != null) {
        final batchFields = readProtoFields(batchMsg);
        final imeC = batchFields[1]?.first.asInt() ?? 0;
        final fldC = batchFields[2]?.first.asInt() ?? 0;
        final editInfo = batchFields[3]?.first.bytes;
        if (editInfo != null) {
          final imeObj = readProtoFields(editInfo)[2]?.first.bytes;
          if (imeObj != null) {
            final text = readProtoFields(imeObj)[3]?.first.asString() ?? '';
            sentImeEdits.add((imeC, fldC, text));
          }
        }
      }
      final appLinkMsg = fields[90]?.first.bytes;
      if (appLinkMsg != null) {
        final link = readProtoFields(appLinkMsg)[1]?.first.asString();
        if (link != null && link.isNotEmpty) sentAppLinks.add(link);
      }
    }
  }

  @override
  Future<void> closeSocket(String channelId) async {}

  @override
  Future<TlsCertParamsV13> getCertParams(String channelId) async => TlsCertParamsV13(
        clientModulus: Uint8List(4),
        clientExponent: Uint8List(4),
        serverModulus: Uint8List(4),
        serverExponent: Uint8List(4),
      );

  @override
  Future<bool> adbAuthorize(String host) async => adbAvailable;

  @override
  Future<bool> adbLaunchApp(String host, List<String> packages) async {
    if (!adbAvailable) return false;
    adbLaunchedPackages.add(packages);
    return true;
  }

  @override
  Future<bool> adbOpenSettings(String host) async => adbAvailable;

  @override
  Future<Map<String, dynamic>?> adbGetTvStatus(String host) async => null;

  final List<bool> setPictureOffCalls = [];
  final List<int> setBacklightCalls = [];
  final List<String> setSoundPresetCalls = [];
  final List<String> installedApkPaths = [];
  int smartPlayPauseCount = 0;
  int rebootCount = 0;
  int shutdownCount = 0;
  bool boosted = false;

  @override
  Future<bool> adbSetBacklight(String host, int value) async {
    if (!adbAvailable) return false;
    setBacklightCalls.add(value);
    return true;
  }

  @override
  Future<bool> adbSetVolume(String host, int value) async {
    return adbAvailable;
  }

  @override
  Future<bool> adbSetPictureOff(String host, bool off) async {
    if (!adbAvailable) return false;
    setPictureOffCalls.add(off);
    return true;
  }

  @override
  Future<bool> adbSetNightVisual(String host, int backlight, bool blueLight) async => adbAvailable;

  @override
  Future<bool> adbSetSoundPreset(String host, String preset) async {
    if (!adbAvailable) return false;
    setSoundPresetCalls.add(preset);
    return true;
  }

  @override
  Future<Map<String, dynamic>?> adbBoostTv(String host) async {
    if (!adbAvailable) return null;
    boosted = true;
    return {'freedStorageMb': 120, 'freeStorageMb': 9000, 'freeRamMb': 700};
  }

  @override
  Future<Map<String, dynamic>?> pickApkFile() async => {
        'path': '/tmp/smarttube.apk',
        'name': 'smarttube.apk',
        'size': 123456,
      };

  @override
  Future<Map<String, dynamic>?> adbInstallApk(String host, String localPath) async {
    if (!adbAvailable) return {'ok': false, 'message': 'offline'};
    installedApkPaths.add(localPath);
    return {'ok': true, 'message': 'Success'};
  }

  @override
  Future<bool> adbSmartPlayPause(String host) async {
    if (!adbAvailable) return false;
    smartPlayPauseCount++;
    return true;
  }

  @override
  Future<bool> adbRebootTv(String host) async {
    if (!adbAvailable) return false;
    rebootCount++;
    return true;
  }

  @override
  Future<bool> adbShutdownTv(String host) async {
    if (!adbAvailable) return false;
    shutdownCount++;
    return true;
  }

  void dispose() {
    _events.close();
    _progress.close();
    _hwKeys.close();
    _shares.close();
    _sleepEvents.close();
  }
}

void main() {
  test('Sleep Timer counts down custom duration, fires Power at 0, and supports cancel', () async {
    SharedPreferences.setMockInitialValues({});
    final transport = _FakeTransportV16();
    final ctrl = RemoteControllerV13(
      transport: transport,
      updateChecker: UpdateCheckerV37(fetcher: (_) async => null),
      reconnectBaseDelay: const Duration(seconds: 30),
    );
    addTearDown(() {
      ctrl.dispose();
      transport.dispose();
    });

    await ctrl.init();
    await ctrl.connectRemote(const TvDevice(ip: '192.168.1.52', name: 'MiTV'));

    ctrl.startSleepTimer(const Duration(seconds: 2));
    expect(ctrl.sleepTimerRemaining, equals(const Duration(seconds: 2)));
    expect(ctrl.sleepTimerFormatted, equals('00:02'));

    await Future<void>.delayed(const Duration(milliseconds: 2400));
    expect(ctrl.sleepTimerRemaining, isNull);
    expect(transport.sentKeyCodes, contains(RemoteKeyCodeV4.power));

    ctrl.startSleepTimer(const Duration(hours: 1, minutes: 30));
    expect(ctrl.sleepTimerFormatted, equals('01:30:00'));
    ctrl.cancelSleepTimer();
    expect(ctrl.sleepTimerRemaining, isNull);
  });

  test('Share YouTube link sends SmartTube URI immediately when connected and queues when offline', () async {
    SharedPreferences.setMockInitialValues({});
    final transport = _FakeTransportV16();
    final ctrl = RemoteControllerV13(
      transport: transport,
      updateChecker: UpdateCheckerV37(fetcher: (_) async => null),
      reconnectBaseDelay: const Duration(seconds: 30),
    );
    addTearDown(() {
      ctrl.dispose();
      transport.dispose();
    });

    await ctrl.init();

    final queuedOk = await ctrl.handleSharedText('ดูคลิปนี้ https://youtu.be/dQw4w9WgXcQ?t=15s');
    expect(queuedOk, isTrue);
    expect(transport.sentAppLinks, isEmpty);

    await ctrl.connectRemote(const TvDevice(ip: '192.168.1.52', name: 'MiTV'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(transport.sentAppLinks, equals(['youtube://play?v=dQw4w9WgXcQ&t=15s']));

    final liveOk = await ctrl.handleSharedText('https://youtube.com/shorts/1234567890A');
    expect(liveOk, isTrue);
    expect(
      transport.sentAppLinks,
      equals([
        'youtube://play?v=dQw4w9WgXcQ&t=15s',
        'youtube://play?v=1234567890A',
      ]),
    );
  });

  test('IME counter resets to 0 on proto3 omitted field and sendText auto-reconnects', () async {
    SharedPreferences.setMockInitialValues({});
    final transport = _FakeTransportV16();
    final ctrl = RemoteControllerV13(
      transport: transport,
      updateChecker: UpdateCheckerV37(fetcher: (_) async => null),
      reconnectBaseDelay: const Duration(seconds: 30),
    );
    addTearDown(() {
      ctrl.dispose();
      transport.dispose();
    });

    await ctrl.init();
    const tv = TvDevice(ip: '192.168.1.52', name: 'MiTV');
    ctrl.pairedIps.add(tv.ip);
    ctrl.activeTv = tv;

    // Single-flight connectRemote deduplicates concurrent calls
    final results = await Future.wait([ctrl.connectRemote(tv), ctrl.connectRemote(tv)]);
    expect(results, equals([true, true]));
    expect(transport.connectCount, equals(1));

    // TV sends imeKeyInject with imeCounter=3, fieldCounter=5
    final appInfo1 = ProtoWriter()
      ..writeVarint(1, 3)
      ..writeString(12, 'org.smarttube.stable');
    final status1 = ProtoWriter()..writeVarint(1, 5);
    final inject1 = ProtoWriter()
      ..writeMessage(1, appInfo1)
      ..writeMessage(2, status1);
    transport.emitRemoteFrame((ProtoWriter()..writeMessage(20, inject1)).toBytes());
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await ctrl.sendText('หนังไทย');
    expect(transport.sentImeEdits.last, equals((3, 5, 'หนังไทย')));

    // TV switches field and omits fieldCounter (proto3 0) -> must reset to 0, NOT stay stuck at 5!
    final appInfo2 = ProtoWriter()
      ..writeVarint(1, 4)
      ..writeString(12, 'com.netflix.ninja');
    final inject2 = ProtoWriter()..writeMessage(1, appInfo2);
    transport.emitRemoteFrame((ProtoWriter()..writeMessage(20, inject2)).toBytes());
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await ctrl.sendText('action');
    expect(transport.sentImeEdits.last, equals((4, 0, 'action')));
  });

  test('toggleAudioOnly uses true panel power_picture_off via ADB', () async {
    SharedPreferences.setMockInitialValues({});
    final transport = _FakeTransportV16()..adbAvailable = true;
    final ctrl = RemoteControllerV13(
      transport: transport,
      updateChecker: UpdateCheckerV37(fetcher: (_) async => null),
      reconnectBaseDelay: const Duration(seconds: 30),
    );
    addTearDown(() {
      ctrl.dispose();
      transport.dispose();
    });

    await ctrl.init();
    ctrl.activeTv = const TvDevice(ip: '192.168.1.52', name: 'MiTV');

    expect(await ctrl.toggleAudioOnly(), isTrue);
    expect(ctrl.audioOnlyEnabled, isTrue);
    expect(transport.setPictureOffCalls, equals([true]));

    expect(await ctrl.toggleAudioOnly(), isTrue);
    expect(ctrl.audioOnlyEnabled, isFalse);
    expect(transport.setPictureOffCalls, equals([true, false]));
  });

  test('v23 Thai voice commands control screen-off, dynamic backlight, dynamic sleep timer, sound, and boost', () async {
    SharedPreferences.setMockInitialValues({});
    final transport = _FakeTransportV16()..adbAvailable = true;
    final ctrl = RemoteControllerV13(
      transport: transport,
      updateChecker: UpdateCheckerV37(fetcher: (_) async => null),
      reconnectBaseDelay: const Duration(seconds: 30),
    );
    addTearDown(() {
      ctrl.dispose();
      transport.dispose();
    });

    await ctrl.init();
    ctrl.activeTv = const TvDevice(ip: '192.168.1.52', name: 'MiTV');

    await ctrl.handleRecognizedSpeech('ดับจอ');
    expect(ctrl.audioOnlyEnabled, isTrue);
    await ctrl.handleRecognizedSpeech('เปิดจอ');
    expect(ctrl.audioOnlyEnabled, isFalse);

    await ctrl.handleRecognizedSpeech('แสง 35');
    expect(transport.setBacklightCalls.last, equals(35));

    await ctrl.handleRecognizedSpeech('ตั้งปิด 1 ชั่วโมง 20 นาที');
    expect(ctrl.sleepTimerRemaining, equals(const Duration(minutes: 80)));

    await ctrl.handleRecognizedSpeech('ตั้งปิดครึ่งชั่วโมง');
    expect(ctrl.sleepTimerRemaining, equals(const Duration(minutes: 30)));

    await ctrl.handleRecognizedSpeech('ยกเลิกตั้งเวลา');
    expect(ctrl.sleepTimerRemaining, isNull);

    await ctrl.handleRecognizedSpeech('เสียงดูหนัง');
    expect(transport.setSoundPresetCalls.last, equals('cinema'));

    await ctrl.handleRecognizedSpeech('ล้างแคช');
    expect(transport.boosted, isTrue);
  });

  test('v24 theme preset and APK installer work end-to-end', () async {
    SharedPreferences.setMockInitialValues({});
    final transport = _FakeTransportV16()..adbAvailable = true;
    final ctrl = RemoteControllerV13(
      transport: transport,
      updateChecker: UpdateCheckerV37(fetcher: (_) async => null),
      reconnectBaseDelay: const Duration(seconds: 30),
    );
    addTearDown(() {
      ctrl.dispose();
      transport.dispose();
    });

    await ctrl.init();
    ctrl.activeTv = const TvDevice(ip: '192.168.1.52', name: 'MiTV');

    await ctrl.setThemePreset(AppThemePresetV23.amoled);
    expect(ctrl.themePreset, equals(AppThemePresetV23.amoled));

    expect(await ctrl.pickAndInstallApkToTv(), isTrue);
    expect(transport.installedApkPaths, equals(['/tmp/smarttube.apk']));

    await ctrl.sendPlayPause();
    expect(transport.smartPlayPauseCount, equals(1));

    expect(await ctrl.rebootTv(), isTrue);
    expect(transport.rebootCount, equals(1));

    expect(await ctrl.shutdownTv(), isTrue);
    expect(transport.shutdownCount, equals(1));
  });
}
