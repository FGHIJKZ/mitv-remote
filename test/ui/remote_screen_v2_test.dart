import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/protocol/remote_codec_v2.dart';
import 'package:tv_remote_app/state/remote_controller_v2.dart';
import 'package:tv_remote_app/theme/app_theme_v2.dart';
import 'package:tv_remote_app/ui/remote_screen_v2.dart';

class FakeUiTransportV2 implements TvTransportV2 {
  final List<int> sentKeyCodes = [];
  final List<String> sentTexts = [];
  final List<String> launchedLinks = [];
  final StreamController<TvSocketEventV2> events = StreamController.broadcast();

  @override
  Stream<TvSocketEventV2> get socketEvents => events.stream;

  @override
  Future<List<TvDevice>> scanWifiTvs() async => const [
        TvDevice(ip: '192.168.1.52', name: 'TV', manufacturer: 'Xiaomi', model: 'MiTV-MOOQ1'),
      ];

  @override
  Future<bool> hasIrEmitter() async => true;

  @override
  Future<void> transmitIr(IrPattern pattern) async {}

  @override
  Future<void> connectSocket(String channelId, String host, int port) async {
    if (channelId == 'remote') {
      scheduleMicrotask(() {
        events.add(
          TvSocketEventV2(
            channelId: 'remote',
            type: 'data',
            bytes: frameMessage(
              (ProtoWriter()..writeMessage(40, ProtoWriter()..writeBool(1, true))).toBytes(),
            ),
          ),
        );
      });
    } else if (channelId == 'pairing') {
      scheduleMicrotask(() {
        events.add(
          TvSocketEventV2(
            channelId: 'pairing',
            type: 'data',
            bytes: frameMessage(
              (ProtoWriter()
                    ..writeVarint(1, 2)
                    ..writeVarint(2, 200)
                    ..writeMessage(31, ProtoWriter()))
                  .toBytes(),
            ),
          ),
        );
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
    final root = readProtoFields(Uint8List.sublistView(bytes, offset));
    if (root.containsKey(10)) {
      sentKeyCodes.add(readProtoFields(root[10]!.single.bytes!)[1]!.single.asInt());
    }
    if (root.containsKey(90)) {
      launchedLinks.add(readProtoFields(root[90]!.single.bytes!)[1]!.single.asString());
    }
    if (root.containsKey(21)) {
      final batch = readProtoFields(root[21]!.single.bytes!);
      final edit = readProtoFields(batch[3]!.single.bytes!);
      sentTexts.add(readProtoFields(edit[2]!.single.bytes!)[3]!.single.asString());
    }
  }

  @override
  Future<void> closeSocket(String channelId) async {}

  @override
  Future<TlsCertParamsV2> getCertParams(String channelId) async => TlsCertParamsV2(
        clientModulus: Uint8List.fromList([1]),
        clientExponent: Uint8List.fromList([1]),
        serverModulus: Uint8List.fromList([1]),
        serverExponent: Uint8List.fromList([1]),
      );

  void dispose() => events.close();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('renders Midnight Violet Glass Thai UI, 4 original apps, and Thai keyboard controls', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final transport = FakeUiTransportV2();
    final ctrl = RemoteControllerV2(transport: transport);
    await ctrl.init();
    const tv = TvDevice(ip: '192.168.1.52', name: 'TV', manufacturer: 'Xiaomi', model: 'MiTV-MOOQ1');
    ctrl.pairedIps.add(tv.ip);
    await ctrl.connectRemote(tv);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppThemeV2.dark,
        darkTheme: AppThemeV2.dark,
        themeMode: ThemeMode.dark,
        home: RemoteScreenV2(controller: ctrl),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('รีโมททีวี'), findsOneWidget);
    expect(find.text('ออนไลน์'), findsOneWidget);
    expect(find.text('ทีวีเปิดอยู่'), findsOneWidget);
    expect(find.text('ตกลง'), findsOneWidget);
    expect(find.text('ย้อนกลับ'), findsOneWidget);
    expect(find.text('หน้าหลัก'), findsOneWidget);
    expect(find.text('สลับแอป'), findsOneWidget);
    expect(find.text('พิมพ์'), findsOneWidget);
    expect(find.text('เล่น/หยุด'), findsOneWidget);
    expect(find.text('ปิดเสียง'), findsOneWidget);
    expect(find.text('ตั้งค่าทีวี'), findsOneWidget);
    expect(find.text('แอพ'), findsOneWidget);

    // Tap center OK
    await tester.tap(find.byKey(const Key('btn_ok_v2')));
    await tester.pump();
    expect(transport.sentKeyCodes, contains(RemoteKeyCodeV2.dpadCenter));

    // Open keyboard sheet and verify "พิมพ์ข้อความ…", "ส่งไปทีวี", "ลบ", "Enter"
    await tester.tap(find.byKey(const Key('btn_keyboard_v2')));
    await tester.pumpAndSettle();
    expect(find.text('พิมพ์ข้อความ…'), findsOneWidget);
    expect(find.text('ส่งไปทีวี'), findsOneWidget);
    expect(find.text('ลบ'), findsOneWidget);
    expect(find.text('Enter'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'สวัสดี');
    await tester.tap(find.text('ส่งไปทีวี'));
    await tester.pump();
    expect(transport.sentTexts, equals(['สวัสดี']));

    await tester.tap(find.text('ลบ'));
    await tester.pump();
    await tester.tap(find.text('Enter'));
    await tester.pump();
    expect(transport.sentKeyCodes, containsAllInOrder([RemoteKeyCodeV2.del, RemoteKeyCodeV2.enter]));

    // Dismiss keyboard sheet and open discovery sheet to check "เริ่มจับคู่" button
    await tester.tap(find.byKey(const Key('btn_close_keyboard_v2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('btn_tv_selector_v2')));
    await tester.pumpAndSettle();
    expect(find.text('เริ่มจับคู่'), findsOneWidget);

    ctrl.dispose();
    transport.dispose();
  });

  testWidgets('renders cleanly on narrow 360x740 portrait screen without overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final transport = FakeUiTransportV2();
    final ctrl = RemoteControllerV2(transport: transport);
    await ctrl.init();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppThemeV2.dark,
        darkTheme: AppThemeV2.dark,
        themeMode: ThemeMode.dark,
        home: RemoteScreenV2(controller: ctrl),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    ctrl.dispose();
    transport.dispose();
  });
}
