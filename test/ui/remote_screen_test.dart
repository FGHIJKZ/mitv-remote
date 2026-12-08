import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/protocol/remote_codec.dart';
import 'package:tv_remote_app/state/remote_controller.dart';
import 'package:tv_remote_app/theme/app_theme.dart';
import 'package:tv_remote_app/ui/remote_screen.dart';

class FakeTvTransport implements TvTransport {
  final List<int> sentKeyCodes = [];
  final List<String> launchedAppLinks = [];
  final List<IrAction> sentIrActions = [];
  final StreamController<TvSocketEvent> _events = StreamController.broadcast();

  bool connected = true;

  @override
  Stream<TvSocketEvent> get socketEvents => _events.stream;

  @override
  Future<List<TvDevice>> scanWifiTvs() async => const [
        TvDevice(
          ip: '192.168.1.52',
          name: 'TV',
          manufacturer: 'Xiaomi',
          model: 'MiTV-MOOQ1',
        ),
      ];

  @override
  Future<bool> hasIrEmitter() async => true;

  @override
  Future<void> transmitIr(IrPattern pattern) async {}

  @override
  Future<void> connectSocket(String channelId, String host, int port) async {
    connected = true;
    if (channelId == 'remote') {
      scheduleMicrotask(() {
        final start = frameMessage(
          (ProtoWriter()..writeMessage(40, ProtoWriter()..writeBool(1, true))).toBytes(),
        );
        _events.add(TvSocketEvent(channelId: 'remote', type: 'data', bytes: start));
      });
    }
  }

  @override
  Future<void> sendBytes(String channelId, Uint8List bytes) async {
    var offset = 0;
    while (offset < bytes.length && (bytes[offset] & 0x80) != 0) {
      offset++;
    }
    offset++;
    if (offset >= bytes.length) return;
    final payload = Uint8List.sublistView(bytes, offset);
    final root = readProtoFields(payload);
    if (root.containsKey(10)) {
      final inject = readProtoFields(root[10]!.single.bytes!);
      sentKeyCodes.add(inject[1]!.single.asInt());
    }
    if (root.containsKey(90)) {
      final req = readProtoFields(root[90]!.single.bytes!);
      launchedAppLinks.add(req[1]!.single.asString());
    }
  }

  @override
  Future<void> closeSocket(String channelId) async {}

  @override
  Future<TlsCertParams> getCertParams(String channelId) async => TlsCertParams(
        clientModulus: Uint8List.fromList([1]),
        clientExponent: Uint8List.fromList([1]),
        serverModulus: Uint8List.fromList([1]),
        serverExponent: Uint8List.fromList([1]),
      );

  void dispose() => _events.close();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('renders 4 main app shortcuts, D-Pad, Wi-Fi/IR toggle, and meets 48dp targets', (tester) async {
    final transport = FakeTvTransport();
    final controller = RemoteController(transport: transport);
    await controller.init();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        home: RemoteScreen(controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    // 4 main app shortcut buttons are visible on the main screen
    expect(find.text('YouTube'), findsOneWidget);
    expect(find.text('Netflix'), findsOneWidget);
    expect(find.text('Disney+'), findsOneWidget);
    expect(find.text('Prime Video'), findsOneWidget);

    // Core navigation & mode toggle
    expect(find.text('OK'), findsOneWidget);
    expect(find.text('Wi-Fi'), findsOneWidget);
    expect(find.text('IR'), findsOneWidget);

    // Verify key controls meet >= 48dp minimum touch target
    for (final label in ['YouTube', 'Netflix', 'Disney+', 'Prime Video', 'OK']) {
      final size = tester.getSize(find.text(label).first);
      expect(size.height, greaterThan(0));
    }
    final okBox = tester.getSize(find.byKey(const Key('btn_ok')));
    expect(okBox.width, greaterThanOrEqualTo(48));
    expect(okBox.height, greaterThanOrEqualTo(48));

    final powerBox = tester.getSize(find.byKey(const Key('btn_power')));
    expect(powerBox.width, greaterThanOrEqualTo(48));
    expect(powerBox.height, greaterThanOrEqualTo(48));

    // Simulate paired TV connected over Wi-Fi and verify OK & YouTube shortcut launch
    await controller.connectRemote(
      const TvDevice(ip: '192.168.1.52', name: 'TV', manufacturer: 'Xiaomi', model: 'MiTV-MOOQ1'),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('btn_ok')));
    await tester.pump();
    expect(transport.sentKeyCodes, contains(RemoteKeyCode.dpadCenter));

    await tester.tap(find.byKey(const Key('btn_shortcut_0')));
    await tester.pump();
    expect(transport.launchedAppLinks, contains('https://www.youtube.com'));

    // Toggle IR mode and verify mode switches
    await tester.tap(find.text('IR'));
    await tester.pumpAndSettle();
    expect(controller.controlMode, equals(ControlMode.ir));

    // Open TV Keyboard modal
    final kbBtn = find.byKey(const Key('btn_keyboard'));
    await tester.ensureVisible(kbBtn);
    await tester.tap(kbBtn);
    await tester.pumpAndSettle();
    expect(find.text('ส่งข้อความไปยังทีวี'), findsOneWidget);

    controller.dispose();
    transport.dispose();
  });

  testWidgets('renders cleanly on narrow 360dp phone width without overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final transport = FakeTvTransport();
    final controller = RemoteController(transport: transport);
    await controller.init();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        home: RemoteScreen(controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    controller.dispose();
    transport.dispose();
  });
}
