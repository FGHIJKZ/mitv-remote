import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/protocol/remote_codec_v4.dart';
import 'package:tv_remote_app/services/update_checker_v9.dart';
import 'package:tv_remote_app/state/remote_controller_v9.dart';
import 'package:tv_remote_app/theme/app_theme_v2.dart';
import 'package:tv_remote_app/ui/remote_screen_v9.dart';

class _UiFakeTransportV9 implements TvTransportV9 {
  final List<(int, int)> sentKeyEvents = [];
  final StreamController<TvSocketEventV9> events = StreamController.broadcast();
  final StreamController<double> progress = StreamController.broadcast();

  @override
  Stream<TvSocketEventV9> get socketEvents => events.stream;

  @override
  Stream<double> get updateDownloadProgressStream => progress.stream;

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
          TvSocketEventV9(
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
      final inject = readProtoFields(root[10]!.single.bytes!);
      final code = inject[1]!.single.asInt();
      final dir = inject.containsKey(2) ? inject[2]!.single.asInt() : RemoteDirectionV4.short;
      sentKeyEvents.add((code, dir));
    }
  }

  @override
  Future<TlsCertParamsV9> getCertParams(String channelId) async => TlsCertParamsV9(
        clientModulus: Uint8List.fromList([1]),
        clientExponent: Uint8List.fromList([1]),
        serverModulus: Uint8List.fromList([1]),
        serverExponent: Uint8List.fromList([1]),
      );

  void dispose() {
    events.close();
    progress.close();
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('One-Handed layout places D-Pad & 5-button dock in bottom thumb zone, D-Pad hold sends endLong on release, and picker has zero backup cards', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final transport = _UiFakeTransportV9();
    final ctrl = RemoteControllerV9(
      transport: transport,
      updateChecker: UpdateCheckerV9(fetcher: (_) async => null),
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
        home: RemoteScreenV9(controller: ctrl),
      ),
    );
    await tester.pumpAndSettle();

    // Verify One-Handed vertical order: Apps (upper) -> Volume -> D-Pad -> Bottom 5-button dock
    final appsY = tester.getCenter(find.byKey(const Key('btn_shortcut_v9_0'))).dy;
    final volY = tester.getCenter(find.byKey(const Key('btn_vol_up_v9'))).dy;
    final dpadY = tester.getCenter(find.byKey(const Key('btn_ok_v9'))).dy;
    final dockY = tester.getCenter(find.byKey(const Key('btn_voice_v9'))).dy;
    expect(appsY, lessThan(volY));
    expect(volY, lessThan(dpadY));
    expect(dpadY, lessThan(dockY));

    // Verify D-Pad long press sends BOTH startLong AND endLong on release (no stuck state!)
    await tester.longPress(find.byKey(const Key('btn_dpad_up_v9')));
    await tester.pump();
    expect(
      transport.sentKeyEvents,
      containsAllInOrder([
        (RemoteKeyCodeV4.dpadUp, RemoteDirectionV4.startLong),
        (RemoteKeyCodeV4.dpadUp, RemoteDirectionV4.endLong),
      ]),
    );

    // Long press app card -> custom editor only, ZERO backup preset cards
    await tester.longPress(find.byKey(const Key('btn_shortcut_v9_0')));
    await tester.pumpAndSettle();
    expect(find.text('บันทึกแอปเอง'), findsOneWidget);
    expect(find.text('NETFLIX'), findsNothing);
    expect(find.text('YouTube'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
