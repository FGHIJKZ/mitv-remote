import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/services/update_checker_v5.dart';
import 'package:tv_remote_app/state/remote_controller_v5.dart';
import 'package:tv_remote_app/theme/app_theme_v2.dart';
import 'package:tv_remote_app/ui/remote_screen_v5.dart';

class _UiFakeTransportV5 implements TvTransportV5 {
  final List<int> sentKeys = [];
  final List<String> openedUrls = [];
  final StreamController<TvSocketEventV5> events = StreamController.broadcast();
  final StreamController<Uint8List> voiceChunks = StreamController.broadcast();

  @override
  Stream<TvSocketEventV5> get socketEvents => events.stream;

  @override
  Stream<Uint8List> get voiceAudioChunks => voiceChunks.stream;

  @override
  Future<bool> startVoiceCapture() async => true;

  @override
  Future<void> stopVoiceCapture() async {}

  @override
  Future<bool> hasIrEmitter() async => true;

  @override
  Future<void> transmitIr(IrPattern pattern) async {}

  @override
  Future<List<TvDevice>> scanWifiTvs() async => const [];

  @override
  Future<void> openUrl(String url) async => openedUrls.add(url);

  @override
  Future<void> connectSocket(String channelId, String host, int port) async {
    if (channelId == 'remote') {
      scheduleMicrotask(() {
        events.add(
          TvSocketEventV5(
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
  Future<void> closeSocket(String channelId) async {}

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
  Future<TlsCertParamsV5> getCertParams(String channelId) async => TlsCertParamsV5(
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

class _FakeUpdateCheckerV5 extends UpdateCheckerV5 {
  _FakeUpdateCheckerV5({this.nextUpdate}) : super(fetcher: (_) async => null);

  AppUpdateInfoV5? nextUpdate;

  @override
  Future<AppUpdateInfoV5?> checkForUpdate({String url = UpdateCheckerV5.defaultManifestUrl}) async {
    return nextUpdate;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('shows UpdateDialogV5 popup with changelog, download button, and ไว้ทีหลัง button', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final transport = _UiFakeTransportV5();
    final checker = _FakeUpdateCheckerV5(
      nextUpdate: const AppUpdateInfoV5(
        versionCode: 7,
        versionName: '1.3.0',
        apkUrl: 'https://raw.githubusercontent.com/FGHIJKZ/mitv-remote/main/releases/tv_remote_v6.apk',
        notes: 'เพิ่มป๊อปอัปแจ้งอัปเดตและการ์ดแอปใหม่',
      ),
    );
    final ctrl = RemoteControllerV5(
      transport: transport,
      updateChecker: checker,
      reconnectBaseDelay: const Duration(seconds: 30),
    );
    addTearDown(() {
      ctrl.dispose();
      transport.dispose();
    });

    await ctrl.checkForUpdates();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppThemeV2.dark,
        home: RemoteScreenV5(controller: ctrl),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('dialog_update_v5')), findsOneWidget);
    expect(find.text('รีโมททีวี v1.3.0'), findsOneWidget);
    expect(find.text('v${UpdateCheckerV5.currentVersionName} → v1.3.0'), findsOneWidget);
    expect(find.text('มีเวอร์ชันใหม่'), findsOneWidget);
    expect(find.text('สิ่งใหม่ในเวอร์ชันนี้'), findsOneWidget);
    expect(find.text('เพิ่มป๊อปอัปแจ้งอัปเดตและการ์ดแอปใหม่'), findsOneWidget);
    expect(find.text('ดาวน์โหลดเวอร์ชันใหม่'), findsOneWidget);
    expect(find.text('ไว้ทีหลัง'), findsOneWidget);

    await tester.tap(find.byKey(const Key('btn_update_download_v5')));
    await tester.pump();
    expect(
      transport.openedUrls,
      ['https://raw.githubusercontent.com/FGHIJKZ/mitv-remote/main/releases/tv_remote_v6.apk'],
    );

    await tester.tap(find.byKey(const Key('btn_update_later_v5')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dialog_update_v5')), findsNothing);
    expect(ctrl.availableUpdate, isNull);
  });

  testWidgets('renders 4 matte app cards and backup glass cards without overflow on 360x740', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final transport = _UiFakeTransportV5();
    final ctrl = RemoteControllerV5(
      transport: transport,
      updateChecker: _FakeUpdateCheckerV5(),
      reconnectBaseDelay: const Duration(seconds: 30),
    );
    addTearDown(() {
      ctrl.dispose();
      transport.dispose();
    });
    await ctrl.init();
    await ctrl.connectRemote(const TvDevice(ip: '192.168.1.52', name: 'MiTV'));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppThemeV2.dark,
        home: RemoteScreenV5(controller: ctrl),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('btn_shortcut_v5_0')), findsOneWidget);
    expect(find.byKey(const Key('btn_shortcut_v5_3')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('btn_shortcut_v5_0')));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const Key('btn_shortcut_v5_0')));
    await tester.pumpAndSettle();

    expect(find.text('NETFLIX'), findsOneWidget);
    expect(find.text('YouTube'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
