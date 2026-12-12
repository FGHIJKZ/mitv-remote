import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/protocol/remote_codec_v4.dart';
import 'package:tv_remote_app/services/update_checker_v19.dart';
import 'package:tv_remote_app/state/remote_controller_v13.dart';
import 'package:tv_remote_app/theme/app_theme_v2.dart';
import 'package:tv_remote_app/ui/remote_screen_v16.dart';

class _UiFakeTransportV16 implements TvTransportV13 {
  final StreamController<TvSocketEventV13> _events = StreamController.broadcast();
  final StreamController<double> _progress = StreamController.broadcast();
  final StreamController<String> _hwKeys = StreamController.broadcast();
  final StreamController<String> _shares = StreamController.broadcast();
  final StreamController<Map<String, dynamic>> _sleepEvents = StreamController.broadcast();

  final List<int> sentKeyCodes = [];
  final List<String> sentTexts = [];
  final List<String> sentAppLinks = [];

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

  @override
  Future<bool> adbAuthorize(String host) async => false;

  @override
  Future<bool> adbLaunchApp(String host, List<String> packages) async => false;

  @override
  Future<bool> adbOpenSettings(String host) async => false;

  void dispose() {
    _events.close();
    _progress.close();
    _hwKeys.close();
    _shares.close();
    _sleepEvents.close();
  }
}

void main() {
  testWidgets(
    'v16 renders 3x2 2-page Dark Glassmorphism cards, launches App Links, swaps cards, and syncs volume',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final transport = _UiFakeTransportV16();
      final ctrl = RemoteControllerV13(
        transport: transport,
        updateChecker: UpdateCheckerV19(fetcher: (_) async => null),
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
          home: RemoteScreenV16(controller: ctrl),
        ),
      );
      await tester.pumpAndSettle();

      // 1) Page 1 shows 6 cards (0..5) including Netflix (slot 4) -> tapping launches App Link
      expect(find.byKey(const Key('btn_shortcut_v16_0')), findsOneWidget);
      expect(find.byKey(const Key('btn_shortcut_v16_5')), findsOneWidget);
      await tester.tap(find.byKey(const Key('btn_shortcut_v16_4')));
      await tester.pump();
      expect(transport.sentAppLinks, contains('https://www.netflix.com/title'));

      // 2) Long-press drag card 0 onto card 1 swaps them
      final firstId = ctrl.shortcuts[0].id;
      final secondId = ctrl.shortcuts[1].id;
      final card0Center = tester.getCenter(find.byKey(const Key('btn_shortcut_v16_0')));
      final card1Center = tester.getCenter(find.byKey(const Key('btn_shortcut_v16_1')));
      final dragCard = await tester.startGesture(card0Center);
      await tester.pump(const Duration(milliseconds: 600));
      await dragCard.moveTo(card1Center);
      await tester.pump();
      await dragCard.up();
      await tester.pumpAndSettle();
      expect(ctrl.shortcuts[0].id, equals(secondId));
      expect(ctrl.shortcuts[1].id, equals(firstId));

      // 3) Swipe to Page 2 -> shows iQIYI..Viu (slots 6..11) and launches iQIYI App Link
      await tester.drag(find.byKey(const Key('app_shortcuts_pager_v16')), const Offset(-320, 0));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('btn_shortcut_v16_6')), findsOneWidget);
      await tester.tap(find.byKey(const Key('btn_shortcut_v16_6')));
      await tester.pump();
      expect(transport.sentAppLinks, contains('https://www.iqiyi.com'));

      // 4) Volume swipe works smoothly
      final volCenter = tester.getCenter(find.byKey(const Key('vol_swipe_area_v16')));
      await tester.dragFrom(volCenter, const Offset(64, 0));
      await tester.pump(const Duration(milliseconds: 700));
      expect(transport.sentKeyCodes.where((k) => k == RemoteKeyCodeV4.volumeUp).length, greaterThanOrEqualTo(2));
    },
  );
}
