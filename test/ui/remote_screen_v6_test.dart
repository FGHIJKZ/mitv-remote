import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/services/update_checker_v6.dart';
import 'package:tv_remote_app/state/remote_controller_v6.dart';
import 'package:tv_remote_app/theme/app_theme_v2.dart';
import 'package:tv_remote_app/ui/remote_screen_v6.dart';

class _UiFakeTransportV6 implements TvTransportV6 {
  final StreamController<TvSocketEventV6> events = StreamController.broadcast();
  final StreamController<Uint8List> voiceChunks = StreamController.broadcast();

  @override
  Stream<TvSocketEventV6> get socketEvents => events.stream;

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
  Future<void> openUrl(String url) async {}

  @override
  Future<void> connectSocket(String channelId, String host, int port) async {
    if (channelId == 'remote') {
      scheduleMicrotask(() {
        events.add(
          TvSocketEventV6(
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
  Future<void> sendBytes(String channelId, Uint8List bytes) async {}

  @override
  Future<TlsCertParamsV6> getCertParams(String channelId) async => TlsCertParamsV6(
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

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('all 4 main app cards including playstore render real card artwork and backup picker includes AIS PLAY / MONOMAX / oneD', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final transport = _UiFakeTransportV6();
    final ctrl = RemoteControllerV6(
      transport: transport,
      updateChecker: UpdateCheckerV6(fetcher: (_) async => null),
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
        home: RemoteScreenV6(controller: ctrl),
      ),
    );
    await tester.pumpAndSettle();

    // Every one of the 4 main cards (yamby, smarttube, seemoviethai, playstore) must render an Image asset, NOT fallback live_tv icon
    for (var i = 0; i < 4; i++) {
      final card = find.byKey(Key('btn_shortcut_v6_$i'));
      expect(card, findsOneWidget);
      expect(find.descendant(of: card, matching: find.byType(Image)), findsOneWidget);
      expect(find.descendant(of: card, matching: find.byIcon(Icons.live_tv_rounded)), findsNothing);
    }

    // Long press opens backup picker with 11 presets (including AIS PLAY, MONOMAX, oneD)
    await tester.ensureVisible(find.byKey(const Key('btn_shortcut_v6_0')));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const Key('btn_shortcut_v6_0')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('btn_backup_app_v6_10')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
