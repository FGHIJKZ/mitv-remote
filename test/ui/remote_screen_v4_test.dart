import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/protocol/remote_codec_v4.dart';
import 'package:tv_remote_app/services/update_checker_v4.dart';
import 'package:tv_remote_app/state/remote_controller_v4.dart';
import 'package:tv_remote_app/theme/app_theme_v2.dart';
import 'package:tv_remote_app/ui/remote_screen_v4.dart';

class _UiFakeTransport implements TvTransportV4 {
  final List<int> sentKeys = [];
  final List<(int, int)> sentKeyEvents = [];
  final List<String> openedUrls = [];
  final StreamController<TvSocketEventV4> events = StreamController.broadcast();
  final StreamController<Uint8List> voiceChunks = StreamController.broadcast();
  bool tvOn = true;

  @override
  Stream<TvSocketEventV4> get socketEvents => events.stream;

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
  Future<void> openUrl(String url) async {
    openedUrls.add(url);
  }

  @override
  Future<void> connectSocket(String channelId, String host, int port) async {
    if (channelId == 'remote') {
      scheduleMicrotask(() {
        events.add(
          TvSocketEventV4(
            channelId: 'remote',
            type: 'data',
            bytes: frameMessage(
              (ProtoWriter()..writeMessage(40, ProtoWriter()..writeBool(1, tvOn))).toBytes(),
            ),
          ),
        );
      });
    }
  }

  void simulatePower(bool isOn) {
    tvOn = isOn;
    events.add(
      TvSocketEventV4(
        channelId: 'remote',
        type: 'data',
        bytes: frameMessage(
          (ProtoWriter()..writeMessage(40, ProtoWriter()..writeBool(1, isOn))).toBytes(),
        ),
      ),
    );
  }

  void simulateDisconnect() {
    events.add(
      const TvSocketEventV4(channelId: 'remote', type: 'closed', message: 'closed'),
    );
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
      final inject = readProtoFields(root[10]!.single.bytes!);
      final code = inject[1]!.single.asInt();
      final dir = inject.containsKey(2) ? inject[2]!.single.asInt() : RemoteDirectionV4.short;
      sentKeys.add(code);
      sentKeyEvents.add((code, dir));
    }
  }

  @override
  Future<TlsCertParamsV4> getCertParams(String channelId) async => TlsCertParamsV4(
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

class _FakeUpdateChecker extends UpdateCheckerV4 {
  _FakeUpdateChecker({this.nextUpdate}) : super(fetcher: (_) async => null);

  AppUpdateInfoV4? nextUpdate;
  int checkCount = 0;

  @override
  Future<AppUpdateInfoV4?> checkForUpdate({String url = UpdateCheckerV4.defaultManifestUrl}) async {
    checkCount++;
    return nextUpdate;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('displays รีโมททีวี, status states, 4 action buttons without สลับแอป, and no overflow on 360x740', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final transport = _UiFakeTransport();
    final ctrl = RemoteControllerV4(
      transport: transport,
      updateChecker: _FakeUpdateChecker(),
      reconnectBaseDelay: const Duration(seconds: 30),
    );
    addTearDown(() {
      ctrl.dispose();
      transport.dispose();
    });
    await ctrl.init();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppThemeV2.dark,
        home: RemoteScreenV4(controller: ctrl),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('รีโมททีวี'), findsOneWidget);
    expect(find.text('ออฟไลน์'), findsOneWidget);
    expect(find.text('สลับแอป'), findsNothing);

    expect(find.text('ย้อนกลับ'), findsOneWidget);
    expect(find.text('หน้าหลัก'), findsOneWidget);
    expect(find.text('สั่งด้วยเสียง'), findsOneWidget);
    expect(find.text('พิมพ์'), findsOneWidget);
    expect(find.text('เล่น/หยุด'), findsOneWidget);

    await ctrl.connectRemote(const TvDevice(ip: '192.168.1.52', name: 'MiTV'));
    await tester.pump();
    expect(find.text('ออนไลน์'), findsOneWidget);

    transport.simulatePower(false);
    await tester.pump();
    expect(find.text('ทีวีปิดอยู่'), findsOneWidget);

    transport.simulateDisconnect();
    await tester.pump();
    expect(find.text('ออฟไลน์'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping ตั้งค่าทีวี runs Home -> Up -> Right x2 -> OK macro', (tester) async {
    final transport = _UiFakeTransport();
    final ctrl = RemoteControllerV4(
      transport: transport,
      updateChecker: _FakeUpdateChecker(),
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
        home: RemoteScreenV4(controller: ctrl),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('btn_voice_v4')));
    await tester.pump();
    expect(transport.sentKeys, contains(RemoteKeyCodeV4.search));

    await tester.tap(find.byKey(const Key('btn_settings_v4')));
    await tester.pump(const Duration(seconds: 3));

    expect(
      transport.sentKeys,
      [
        RemoteKeyCodeV4.search,
        RemoteKeyCodeV4.home,
        RemoteKeyCodeV4.dpadUp,
        RemoteKeyCodeV4.dpadRight,
        RemoteKeyCodeV4.dpadRight,
        RemoteKeyCodeV4.dpadCenter,
      ],
    );
  });

  testWidgets('shows update banner when update available and supports QuickTools update check + manual IR toggle', (tester) async {
    final transport = _UiFakeTransport();
    final checker = _FakeUpdateChecker(
      nextUpdate: const AppUpdateInfoV4(
        versionCode: 5,
        versionName: '1.3.0',
        apkUrl: 'https://raw.githubusercontent.com/FGHIJKZ/mitv-remote/main/releases/tv_remote_v4.apk',
        notes: 'New features',
      ),
    );
    final ctrl = RemoteControllerV4(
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
        home: RemoteScreenV4(controller: ctrl),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('มีอัปเดตเวอร์ชั่นใหม่'), findsOneWidget);
    expect(find.text('อัปเดตเลย'), findsOneWidget);

    await tester.tap(find.text('อัปเดตเลย'));
    await tester.pump();
    expect(
      transport.openedUrls,
      ['https://raw.githubusercontent.com/FGHIJKZ/mitv-remote/main/releases/tv_remote_v4.apk'],
    );

    await tester.tap(find.byKey(const Key('btn_more_tools_v4')));
    await tester.pumpAndSettle();

    expect(find.text('โหมด Wi-Fi'), findsOneWidget);
    expect(find.text('โหมดอินฟราเรด (IR)'), findsOneWidget);
    expect(find.text('ตรวจสอบอัปเดต'), findsOneWidget);

    await tester.tap(find.text('ตรวจสอบอัปเดต'));
    await tester.pumpAndSettle();
    expect(checker.checkCount, 2);
  });

  testWidgets('holding power sends startLong and endLong, play/pause uses play+pause icon, and app picker uses glass cards', (tester) async {
    final transport = _UiFakeTransport();
    final ctrl = RemoteControllerV4(
      transport: transport,
      updateChecker: _FakeUpdateChecker(),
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
        home: RemoteScreenV4(controller: ctrl),
      ),
    );
    await tester.pumpAndSettle();

    // Play/Pause shows both play and pause icons
    final playPauseBtn = find.byKey(const Key('btn_play_pause_v4'));
    expect(find.descendant(of: playPauseBtn, matching: find.byIcon(Icons.play_arrow_rounded)), findsOneWidget);
    expect(find.descendant(of: playPauseBtn, matching: find.byIcon(Icons.pause_rounded)), findsOneWidget);

    // Long press Power sends startLong then endLong
    await tester.longPress(find.byKey(const Key('btn_power_v4')));
    await tester.pump();
    expect(
      transport.sentKeyEvents,
      containsAllInOrder([
        (RemoteKeyCodeV4.power, RemoteDirectionV4.startLong),
        (RemoteKeyCodeV4.power, RemoteDirectionV4.endLong),
      ]),
    );

    // Long press first app card opens glassmorphic picker without ChoiceChips
    await tester.ensureVisible(find.byKey(const Key('btn_shortcut_v4_0')));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const Key('btn_shortcut_v4_0')));
    await tester.pumpAndSettle();
    expect(find.text('เลือกแอปสำหรับช่องที่ 1'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.text('NETFLIX'), findsOneWidget);
  });

  testWidgets('holding volume up/down repeats volume steps continuously and voice button toggles listening state', (tester) async {
    final transport = _UiFakeTransport();
    final ctrl = RemoteControllerV4(
      transport: transport,
      updateChecker: _FakeUpdateChecker(),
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
        home: RemoteScreenV4(controller: ctrl),
      ),
    );
    await tester.pumpAndSettle();

    // Hold volume up for ~600ms -> should send multiple volumeUp events
    final volUpCenter = tester.getCenter(find.byKey(const Key('btn_vol_up_v4')));
    final gestureUp = await tester.startGesture(volUpCenter);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 450));
    await gestureUp.up();
    await tester.pump();
    final volUpCount = transport.sentKeys.where((k) => k == RemoteKeyCodeV4.volumeUp).length;
    expect(volUpCount, greaterThanOrEqualTo(3));

    // Hold volume down for ~600ms -> should send multiple volumeDown events
    final volDownCenter = tester.getCenter(find.byKey(const Key('btn_vol_down_v4')));
    final gestureDown = await tester.startGesture(volDownCenter);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 450));
    await gestureDown.up();
    await tester.pump();
    final volDownCount = transport.sentKeys.where((k) => k == RemoteKeyCodeV4.volumeDown).length;
    expect(volDownCount, greaterThanOrEqualTo(3));

    // Voice button toggles active listening label
    await tester.tap(find.byKey(const Key('btn_voice_v4')));
    await tester.pump();
    expect(ctrl.isVoiceListening, isTrue);
    expect(find.text('กำลังฟัง...'), findsOneWidget);

    await tester.tap(find.byKey(const Key('btn_voice_v4')));
    await tester.pump();
    expect(ctrl.isVoiceListening, isFalse);
    expect(find.text('สั่งด้วยเสียง'), findsOneWidget);
  });
}
