import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/protocol/remote_codec_v4.dart';
import 'package:tv_remote_app/services/update_checker_v13.dart';
import 'package:tv_remote_app/state/remote_controller_v13.dart';

class _FakeTransportV12 implements TvTransportV13 {
  final StreamController<TvSocketEventV13> _events = StreamController.broadcast();
  final StreamController<double> _progress = StreamController.broadcast();
  final StreamController<String> _hwKeys = StreamController.broadcast();
  final StreamController<String> _shares = StreamController.broadcast();

  final List<int> sentKeyCodes = [];
  final List<String> sentAppLinks = [];
  String? initialSharedText;

  @override
  Stream<TvSocketEventV13> get socketEvents => _events.stream;

  @override
  Stream<double> get updateDownloadProgressStream => _progress.stream;

  @override
  Stream<String> get hardwareKeyEvents => _hwKeys.stream;

  @override
  Stream<String> get sharedTextEvents => _shares.stream;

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

  @override
  Future<void> connectSocket(String channelId, String host, int port) async {
    if (channelId == 'remote') {
      final start = ProtoWriter()..writeVarint(1, 1);
      final msg = (ProtoWriter()..writeMessage(40, start)).toBytes();
      scheduleMicrotask(() {
        _events.add(TvSocketEventV13(channelId: 'remote', type: 'data', bytes: frameMessage(msg)));
      });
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

  void dispose() {
    _events.close();
    _progress.close();
    _hwKeys.close();
    _shares.close();
  }
}

void main() {
  test('Sleep Timer counts down custom duration, fires Power at 0, and supports cancel', () async {
    SharedPreferences.setMockInitialValues({});
    final transport = _FakeTransportV12();
    final ctrl = RemoteControllerV13(
      transport: transport,
      updateChecker: UpdateCheckerV13(fetcher: (_) async => null),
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

    await Future<void>.delayed(const Duration(milliseconds: 2300));
    expect(ctrl.sleepTimerRemaining, isNull);
    expect(transport.sentKeyCodes, contains(RemoteKeyCodeV4.power));

    ctrl.startSleepTimer(const Duration(hours: 1, minutes: 30));
    expect(ctrl.sleepTimerFormatted, equals('01:30:00'));
    ctrl.cancelSleepTimer();
    expect(ctrl.sleepTimerRemaining, isNull);
  });

  test('Share YouTube link sends AppLink immediately when connected and queues when offline', () async {
    SharedPreferences.setMockInitialValues({});
    final transport = _FakeTransportV12();
    final ctrl = RemoteControllerV13(
      transport: transport,
      updateChecker: UpdateCheckerV13(fetcher: (_) async => null),
      reconnectBaseDelay: const Duration(seconds: 30),
    );
    addTearDown(() {
      ctrl.dispose();
      transport.dispose();
    });

    await ctrl.init();

    // Offline share -> queued, then flushed automatically on connect
    final queuedOk = await ctrl.handleSharedText('ดูคลิปนี้ https://youtu.be/dQw4w9WgXcQ?t=15s');
    expect(queuedOk, isTrue);
    expect(transport.sentAppLinks, isEmpty);

    await ctrl.connectRemote(const TvDevice(ip: '192.168.1.52', name: 'MiTV'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(transport.sentAppLinks, equals(['https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=15s']));

    // Connected share -> sent immediately
    final liveOk = await ctrl.handleSharedText('https://youtube.com/shorts/1234567890A');
    expect(liveOk, isTrue);
    expect(
      transport.sentAppLinks,
      equals([
        'https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=15s',
        'https://www.youtube.com/watch?v=1234567890A',
      ]),
    );
  });
}
