import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/protocol/remote_codec_v4.dart';
import 'package:tv_remote_app/services/update_checker_v14.dart';
import 'package:tv_remote_app/state/remote_controller_v13.dart';
import 'package:tv_remote_app/theme/app_theme_v2.dart';
import 'package:tv_remote_app/ui/remote_screen_v14.dart';

class _UiFakeTransportV14 implements TvTransportV13 {
  final StreamController<TvSocketEventV13> _events = StreamController.broadcast();
  final StreamController<double> _progress = StreamController.broadcast();
  final StreamController<String> _hwKeys = StreamController.broadcast();
  final StreamController<String> _shares = StreamController.broadcast();

  final List<int> sentKeyCodes = [];
  final List<String> sentTexts = [];
  final List<String> sentAppLinks = [];

  @override
  Stream<TvSocketEventV13> get socketEvents => _events.stream;

  @override
  Stream<double> get updateDownloadProgressStream => _progress.stream;

  @override
  Stream<String> get hardwareKeyEvents => _hwKeys.stream;

  @override
  Stream<String> get sharedTextEvents => _shares.stream;

  @override
  Future<String?> getInitialSharedText() async => null;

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
      final batchMsg = fields[21]?.first.bytes;
      if (batchMsg != null) {
        final editInfo = readProtoFields(batchMsg)[3]?.first.bytes;
        if (editInfo != null) {
          final imeObj = readProtoFields(editInfo)[2]?.first.bytes;
          if (imeObj != null) {
            final text = readProtoFields(imeObj)[3]?.first.asString();
            if (text != null && text.isNotEmpty) sentTexts.add(text);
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

  void dispose() {
    _events.close();
    _progress.close();
    _hwKeys.close();
    _shares.close();
  }
}

void main() {
  testWidgets(
    'v14 supports smooth volume drag, touchpad double-tap back, slower drag-hold, and SmartTube URI',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      const clipboardText = 'https://youtu.be/dQw4w9WgXcQ';
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall call) async {
          if (call.method == 'Clipboard.getData') {
            return <String, dynamic>{'text': clipboardText};
          }
          return null;
        },
      );
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });

      final transport = _UiFakeTransportV14();
      final ctrl = RemoteControllerV13(
        transport: transport,
        updateChecker: UpdateCheckerV14(fetcher: (_) async => null),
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
          home: RemoteScreenV14(controller: ctrl),
        ),
      );
      await tester.pumpAndSettle();

      // 1) Smooth optimistic volume bar swipe sends paced volumeUp / volumeDown steps
      final volCenter = tester.getCenter(find.byKey(const Key('vol_swipe_area_v14')));
      await tester.dragFrom(volCenter, const Offset(56, 0));
      await tester.pump(const Duration(milliseconds: 450));
      expect(transport.sentKeyCodes.where((k) => k == RemoteKeyCodeV4.volumeUp).length, greaterThanOrEqualTo(2));

      await tester.dragFrom(volCenter, const Offset(-56, 0));
      await tester.pump(const Duration(milliseconds: 450));
      expect(transport.sentKeyCodes.where((k) => k == RemoteKeyCodeV4.volumeDown).length, greaterThanOrEqualTo(2));

      // 2) Switch to Touchpad -> verify single tap = OK, double tap = Back (no OK), and slower drag-hold
      await tester.tap(find.byKey(const Key('btn_mode_touchpad_v12')));
      await tester.pumpAndSettle();
      final touchpadFinder = find.byKey(const Key('touchpad_surface_v14'));
      expect(touchpadFinder, findsOneWidget);
      expect(find.text('แตะ 2 ครั้งเพื่อย้อนกลับ'), findsOneWidget);

      // Single tap -> OK after 220ms window
      transport.sentKeyCodes.clear();
      await tester.tap(touchpadFinder);
      await tester.pump(const Duration(milliseconds: 260));
      expect(transport.sentKeyCodes, equals([RemoteKeyCodeV4.dpadCenter]));

      // Double tap -> Back only (no accidental OK)
      transport.sentKeyCodes.clear();
      await tester.tap(touchpadFinder);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tap(touchpadFinder);
      await tester.pump(const Duration(milliseconds: 260));
      expect(transport.sentKeyCodes, equals([RemoteKeyCodeV4.back]));

      // Slower drag-and-hold (280ms initial delay + 240ms repeat) and stops immediately on release
      transport.sentKeyCodes.clear();
      final padCenter = tester.getCenter(touchpadFinder);
      final gesture = await tester.startGesture(padCenter);
      await gesture.moveBy(const Offset(20, 0));
      await tester.pump();
      await gesture.moveBy(const Offset(35, 0));
      await tester.pump();
      // Initial step fired; hold for 600ms -> 280ms delay + 1 repeat at 520ms => 2 steps total
      await tester.pump(const Duration(milliseconds: 600));
      final countWhileHeld = transport.sentKeyCodes.where((k) => k == RemoteKeyCodeV4.dpadRight).length;
      expect(countWhileHeld, equals(2));

      await gesture.up();
      await tester.pump(const Duration(milliseconds: 500));
      final countAfterRelease = transport.sentKeyCodes.where((k) => k == RemoteKeyCodeV4.dpadRight).length;
      expect(countAfterRelease, equals(countWhileHeld));

      // 3) Open QuickTools -> tap วางลิงก์ YouTube เปิดบนทีวี -> sends SmartTube youtube://play URI
      await tester.tap(find.byKey(const Key('btn_more_tools_v12')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('btn_paste_youtube_v12')));
      await tester.tap(find.byKey(const Key('btn_paste_youtube_v12')));
      await tester.pumpAndSettle();
      expect(transport.sentAppLinks, equals(['youtube://play?v=dQw4w9WgXcQ']));
    },
  );
}
