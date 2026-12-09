import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/protocol/remote_codec_v4.dart';
import 'package:tv_remote_app/services/update_checker_v10.dart';
import 'package:tv_remote_app/state/remote_controller_v10.dart';
import 'package:tv_remote_app/theme/app_theme_v2.dart';
import 'package:tv_remote_app/ui/remote_screen_v10.dart';

class _UiFakeTransportV10 implements TvTransportV10 {
  final List<int> sentKeys = [];
  final StreamController<TvSocketEventV10> events = StreamController.broadcast();
  final StreamController<double> progress = StreamController.broadcast();
  final StreamController<String> hwKeys = StreamController.broadcast();

  @override
  Stream<TvSocketEventV10> get socketEvents => events.stream;

  @override
  Stream<double> get updateDownloadProgressStream => progress.stream;

  @override
  Stream<String> get hardwareKeyEvents => hwKeys.stream;

  @override
  Future<void> setInterceptVolumeKeys(bool enabled) async {}

  @override
  Future<bool> sendWakeOnLan(String mac, {String? tvIp}) async => true;

  @override
  Future<String> downloadAndInstallApk(String url) async => 'INSTALLING';

  @override
  Future<String?> recognizeSpeech({String prompt = ''}) async => null;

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
          TvSocketEventV10(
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
  Future<TlsCertParamsV10> getCertParams(String channelId) async => TlsCertParamsV10(
        clientModulus: Uint8List.fromList([1]),
        clientExponent: Uint8List.fromList([1]),
        serverModulus: Uint8List.fromList([1]),
        serverExponent: Uint8List.fromList([1]),
      );

  void dispose() {
    events.close();
    progress.close();
    hwKeys.close();
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('supports D-Pad/Touchpad toggle, Touchpad swipe & tap, Rewind/FastForward buttons, and zero overflow on 360x740', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final transport = _UiFakeTransportV10();
    final ctrl = RemoteControllerV10(
      transport: transport,
      updateChecker: UpdateCheckerV10(fetcher: (_) async => null),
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
        home: RemoteScreenV10(controller: ctrl),
      ),
    );
    await tester.pumpAndSettle();

    // Rewind and Fast-Forward buttons send mediaRewind & mediaFastForward
    await tester.tap(find.byKey(const Key('btn_rewind_v10')));
    await tester.tap(find.byKey(const Key('btn_fast_forward_v10')));
    await tester.pump();
    expect(
      transport.sentKeys,
      containsAllInOrder([RemoteKeyCodeV4.mediaRewind, RemoteKeyCodeV4.mediaFastForward]),
    );

    // Switch to Touchpad mode
    await tester.tap(find.byKey(const Key('btn_mode_touchpad_v10')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('touchpad_surface_v10')), findsOneWidget);

    // Swipe right & tap on Touchpad
    await tester.drag(find.byKey(const Key('touchpad_surface_v10')), const Offset(80, 0));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.byKey(const Key('touchpad_surface_v10')));
    await tester.pump(const Duration(milliseconds: 250));
    expect(
      transport.sentKeys,
      containsAllInOrder([RemoteKeyCodeV4.dpadRight, RemoteKeyCodeV4.dpadCenter]),
    );
    expect(tester.takeException(), isNull);
  });
}
