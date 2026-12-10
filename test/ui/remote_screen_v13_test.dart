import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/protocol/remote_codec_v4.dart';
import 'package:tv_remote_app/services/update_checker_v13.dart';
import 'package:tv_remote_app/state/remote_controller_v13.dart';
import 'package:tv_remote_app/theme/app_theme_v2.dart';
import 'package:tv_remote_app/ui/remote_screen_v13.dart';

class _UiFakeTransportV12 implements TvTransportV13 {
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
    'v12 removes rewind/ff, expands drag-hold touchpad, supports volume swipe and YouTube paste',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      String clipboardText = 'https://youtu.be/dQw4w9WgXcQ';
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

      final transport = _UiFakeTransportV12();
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

      await tester.pumpWidget(
        MaterialApp(
          theme: AppThemeV2.dark,
          home: RemoteScreenV13(controller: ctrl),
        ),
      );
      await tester.pumpAndSettle();

      // 1) Flanking Rewind/Fast-Forward buttons are removed
      expect(find.byKey(const Key('btn_rewind_v12')), findsNothing);
      expect(find.byKey(const Key('btn_fast_forward_v12')), findsNothing);

      // 2) Volume bar horizontal swipe adjusts volume right (+up) and left (-down)
      final volCenter = tester.getCenter(find.byKey(const Key('vol_swipe_area_v12')));
      await tester.dragFrom(volCenter, const Offset(60, 0));
      await tester.pump();
      expect(transport.sentKeyCodes.where((k) => k == RemoteKeyCodeV4.volumeUp).length, greaterThanOrEqualTo(2));

      await tester.dragFrom(volCenter, const Offset(-60, 0));
      await tester.pump();
      expect(transport.sentKeyCodes.where((k) => k == RemoteKeyCodeV4.volumeDown).length, greaterThanOrEqualTo(2));

      // 3) Switch to full-width Touchpad & verify drag-and-hold repeats and stops on release
      await tester.tap(find.byKey(const Key('btn_mode_touchpad_v12')));
      await tester.pumpAndSettle();
      final touchpadFinder = find.byKey(const Key('touchpad_surface_v12'));
      expect(touchpadFinder, findsOneWidget);
      expect(tester.getSize(touchpadFinder).width, greaterThan(300));

      transport.sentKeyCodes.clear();
      final padCenter = tester.getCenter(touchpadFinder);
      final gesture = await tester.startGesture(padCenter);
      await gesture.moveBy(const Offset(25, 0));
      await tester.pump();
      await gesture.moveBy(const Offset(35, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      final countWhileHeld = transport.sentKeyCodes.where((k) => k == RemoteKeyCodeV4.dpadRight).length;
      expect(countWhileHeld, greaterThanOrEqualTo(2));

      await gesture.up();
      await tester.pump(const Duration(milliseconds: 350));
      final countAfterRelease = transport.sentKeyCodes.where((k) => k == RemoteKeyCodeV4.dpadRight).length;
      expect(countAfterRelease, equals(countWhileHeld));

      // 4) Open QuickTools -> tap วางลิงก์ YouTube เปิดบนทีวี
      await tester.tap(find.byKey(const Key('btn_more_tools_v12')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('btn_paste_youtube_v12')));
      await tester.tap(find.byKey(const Key('btn_paste_youtube_v12')));
      await tester.pumpAndSettle();
      expect(transport.sentAppLinks, equals(['https://www.youtube.com/watch?v=dQw4w9WgXcQ']));
    },
  );
}
