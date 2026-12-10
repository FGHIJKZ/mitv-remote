import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/protocol/remote_codec_v4.dart';
import 'package:tv_remote_app/services/update_checker_v15.dart';
import 'package:tv_remote_app/state/remote_controller_v13.dart';
import 'package:tv_remote_app/theme/app_theme_v2.dart';
import 'package:tv_remote_app/ui/remote_screen_v15.dart';

class _UiFakeTransportV15 implements TvTransportV13 {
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
    'v15 supports drag-to-swap app cards, TV-synced volume swipe, and long-press back touchpad',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final transport = _UiFakeTransportV15();
      final ctrl = RemoteControllerV13(
        transport: transport,
        updateChecker: UpdateCheckerV15(fetcher: (_) async => null),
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
          home: RemoteScreenV15(controller: ctrl),
        ),
      );
      await tester.pumpAndSettle();

      // 1) Long-press drag app card 0 onto card 1 swaps their order
      expect(find.text('กดค้างลากสลับตำแหน่ง'), findsOneWidget);
      final firstId = ctrl.shortcuts[0].id;
      final secondId = ctrl.shortcuts[1].id;
      final card0Center = tester.getCenter(find.byKey(const Key('btn_shortcut_v15_0')));
      final card1Center = tester.getCenter(find.byKey(const Key('btn_shortcut_v15_1')));
      final dragCard = await tester.startGesture(card0Center);
      await tester.pump(const Duration(milliseconds: 600));
      await dragCard.moveTo(card1Center);
      await tester.pump();
      await dragCard.up();
      await tester.pumpAndSettle();
      expect(ctrl.shortcuts[0].id, equals(secondId));
      expect(ctrl.shortcuts[1].id, equals(firstId));

      // 2) TV-synced volume swipe sends paced steps without runaway overshoot
      final volCenter = tester.getCenter(find.byKey(const Key('vol_swipe_area_v15')));
      await tester.dragFrom(volCenter, const Offset(64, 0));
      await tester.pump(const Duration(milliseconds: 700));
      expect(transport.sentKeyCodes.where((k) => k == RemoteKeyCodeV4.volumeUp).length, greaterThanOrEqualTo(2));

      await tester.dragFrom(volCenter, const Offset(-64, 0));
      await tester.pump(const Duration(milliseconds: 700));
      expect(transport.sentKeyCodes.where((k) => k == RemoteKeyCodeV4.volumeDown).length, greaterThanOrEqualTo(2));

      // 3) Touchpad: instant single tap = OK, long-press = Back, slower drag-hold
      await tester.tap(find.byKey(const Key('btn_mode_touchpad_v12')));
      await tester.pumpAndSettle();
      final touchpadFinder = find.byKey(const Key('touchpad_surface_v15'));
      expect(touchpadFinder, findsOneWidget);
      expect(find.text('กดค้างเพื่อย้อนกลับ'), findsOneWidget);

      transport.sentKeyCodes.clear();
      await tester.tap(touchpadFinder);
      await tester.pump();
      expect(transport.sentKeyCodes, equals([RemoteKeyCodeV4.dpadCenter]));

      transport.sentKeyCodes.clear();
      await tester.longPress(touchpadFinder);
      await tester.pump();
      expect(transport.sentKeyCodes, equals([RemoteKeyCodeV4.back]));

      transport.sentKeyCodes.clear();
      final padCenter = tester.getCenter(touchpadFinder);
      final gesture = await tester.startGesture(padCenter);
      await gesture.moveBy(const Offset(20, 0));
      await tester.pump();
      await gesture.moveBy(const Offset(35, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      final countWhileHeld = transport.sentKeyCodes.where((k) => k == RemoteKeyCodeV4.dpadRight).length;
      expect(countWhileHeld, equals(2));

      await gesture.up();
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        transport.sentKeyCodes.where((k) => k == RemoteKeyCodeV4.dpadRight).length,
        equals(countWhileHeld),
      );
    },
  );
}
