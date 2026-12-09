import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/protocol/remote_codec_v4.dart';
import 'package:tv_remote_app/services/update_checker_v7.dart';
import 'package:tv_remote_app/state/remote_controller_v7.dart';
import 'package:tv_remote_app/theme/app_theme_v2.dart';
import 'package:tv_remote_app/ui/remote_screen_v7.dart';

class _UiFakeTransportV7 implements TvTransportV7 {
  final List<int> sentKeys = [];
  final List<String> openedUrls = [];
  final StreamController<TvSocketEventV7> events = StreamController.broadcast();
  final StreamController<Uint8List> voiceChunks = StreamController.broadcast();

  @override
  Stream<TvSocketEventV7> get socketEvents => events.stream;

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
          TvSocketEventV7(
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
  Future<TlsCertParamsV7> getCertParams(String channelId) async => TlsCertParamsV7(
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

class _FakeUpdateCheckerV7 extends UpdateCheckerV7 {
  _FakeUpdateCheckerV7({this.nextUpdate}) : super(fetcher: (_) async => null);

  AppUpdateInfoV7? nextUpdate;

  @override
  Future<AppUpdateInfoV7?> checkForUpdate({String url = UpdateCheckerV7.defaultManifestUrl}) async {
    return nextUpdate;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('renders pure vector app cards (no cropped raster images), backup picker, volume hold, and update dialog cleanly on 360x740', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final transport = _UiFakeTransportV7();
    final ctrl = RemoteControllerV7(
      transport: transport,
      updateChecker: _FakeUpdateCheckerV7(
        nextUpdate: const AppUpdateInfoV7(
          versionCode: 9,
          versionName: '1.3.0',
          apkUrl: 'https://example.com/v8.apk',
          notes: 'ทดสอบอัปเดต',
        ),
      ),
      reconnectBaseDelay: const Duration(seconds: 30),
    );
    addTearDown(() {
      ctrl.dispose();
      transport.dispose();
    });
    await ctrl.init();
    await ctrl.connectRemote(const TvDevice(ip: '192.168.1.52', name: 'MiTV'));
    await ctrl.checkForUpdates();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppThemeV2.dark,
        home: RemoteScreenV7(controller: ctrl),
      ),
    );
    await tester.pumpAndSettle();

    // Update modal pops up with ไว้ทีหลัง
    expect(find.byKey(const Key('dialog_update_v7')), findsOneWidget);
    await tester.tap(find.byKey(const Key('btn_update_later_v7')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dialog_update_v7')), findsNothing);

    // All 4 main cards are pure vector (zero raster Image widgets inside cards!)
    for (var i = 0; i < 4; i++) {
      final card = find.byKey(Key('btn_shortcut_v7_$i'));
      expect(card, findsOneWidget);
      expect(find.descendant(of: card, matching: find.byType(Image)), findsNothing);
      expect(find.descendant(of: card, matching: find.byType(CustomPaint)), findsWidgets);
    }

    // Hold volume up repeats steps
    final volUp = tester.getCenter(find.byKey(const Key('btn_vol_up_v7')));
    final g = await tester.startGesture(volUp);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 450));
    await g.up();
    await tester.pump();
    expect(transport.sentKeys.where((k) => k == RemoteKeyCodeV4.volumeUp).length, greaterThanOrEqualTo(3));

    // Backup picker renders all 11 pure vector cards without overflow
    await tester.ensureVisible(find.byKey(const Key('btn_shortcut_v7_0')));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const Key('btn_shortcut_v7_0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('btn_backup_app_v7_10')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
