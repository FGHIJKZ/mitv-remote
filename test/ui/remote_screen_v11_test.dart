import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/services/update_checker_v11.dart';
import 'package:tv_remote_app/state/remote_controller_v11.dart';
import 'package:tv_remote_app/theme/app_theme_v2.dart';
import 'package:tv_remote_app/ui/remote_screen_v11.dart';

class _UiFakeTransportV11 implements TvTransportV11 {
  final List<String> sentTexts = [];
  final StreamController<TvSocketEventV11> events = StreamController.broadcast();
  final StreamController<double> progress = StreamController.broadcast();
  final StreamController<String> hwKeys = StreamController.broadcast();

  @override
  Stream<TvSocketEventV11> get socketEvents => events.stream;

  @override
  Stream<double> get updateDownloadProgressStream => progress.stream;

  @override
  Stream<String> get hardwareKeyEvents => hwKeys.stream;

  @override
  Future<void> setInterceptVolumeKeys(bool enabled) async {}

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
          TvSocketEventV11(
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
    if (root.containsKey(21)) {
      final batch = readProtoFields(root[21]!.single.bytes!);
      final edit = readProtoFields(batch[3]!.single.bytes!);
      final imeObj = readProtoFields(edit[2]!.single.bytes!);
      sentTexts.add(imeObj[3]!.single.asString());
    }
  }

  @override
  Future<TlsCertParamsV11> getCertParams(String channelId) async => TlsCertParamsV11(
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

  testWidgets('supports custom hours+minutes Sleep Timer, clipboard paste-and-send, and has no WoL UI', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.getData') {
          return <String, dynamic>{'text': 'หนังตลก 2026'};
        }
        return null;
      },
    );
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    final transport = _UiFakeTransportV11();
    final ctrl = RemoteControllerV11(
      transport: transport,
      updateChecker: UpdateCheckerV11(fetcher: (_) async => null),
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
        home: RemoteScreenV11(controller: ctrl),
      ),
    );
    await tester.pumpAndSettle();

    // Open QuickTools -> set custom Sleep Timer (1 hr 15 min)
    await tester.tap(find.byKey(const Key('btn_more_tools_v11')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('input_sleep_hours_v11')), '1');
    await tester.enterText(find.byKey(const Key('input_sleep_minutes_v11')), '15');
    await tester.ensureVisible(find.byKey(const Key('btn_start_sleep_v11')));
    await tester.tap(find.byKey(const Key('btn_start_sleep_v11')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('banner_sleep_timer_v11')), findsOneWidget);
    expect(find.textContaining('ปิดทีวีอัตโนมัติใน'), findsOneWidget);

    await tester.tap(find.byKey(const Key('btn_cancel_sleep_banner_v11')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('banner_sleep_timer_v11')), findsNothing);

    // Open Keyboard -> tap วางและส่งจากคลิปบอร์ด
    await tester.tap(find.byKey(const Key('btn_keyboard_v11')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('btn_paste_and_send_v11')));
    await tester.pump();
    expect(transport.sentTexts, equals(['หนังตลก 2026']));

    await tester.tap(find.byKey(const Key('btn_close_keyboard_v2')));
    await tester.pumpAndSettle();

    // Open Discovery sheet -> confirm Wake-on-LAN UI is completely gone
    await tester.tap(find.byKey(const Key('btn_tv_selector_v11')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Wake-on-LAN'), findsNothing);
  });
}
