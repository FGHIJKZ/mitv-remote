import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/services/update_checker_v8.dart';
import 'package:tv_remote_app/state/remote_controller_v8.dart';
import 'package:tv_remote_app/theme/app_theme_v2.dart';
import 'package:tv_remote_app/ui/remote_screen_v8.dart';

class _UiFakeTransportV8 implements TvTransportV8 {
  final List<String> downloadedUrls = [];
  final StreamController<TvSocketEventV8> events = StreamController.broadcast();
  final StreamController<double> progress = StreamController.broadcast();

  @override
  Stream<TvSocketEventV8> get socketEvents => events.stream;

  @override
  Stream<double> get updateDownloadProgressStream => progress.stream;

  @override
  Future<String> downloadAndInstallApk(String url) async {
    downloadedUrls.add(url);
    progress.add(1.0);
    return 'INSTALLING';
  }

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
          TvSocketEventV8(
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
  Future<TlsCertParamsV8> getCertParams(String channelId) async => TlsCertParamsV8(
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

class _FakeUpdateCheckerV8 extends UpdateCheckerV8 {
  _FakeUpdateCheckerV8({this.nextUpdate}) : super(fetcher: (_) async => null);

  AppUpdateInfoV8? nextUpdate;

  @override
  Future<AppUpdateInfoV8?> checkForUpdate({String url = UpdateCheckerV8.defaultManifestUrl}) async {
    return nextUpdate;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('UpdateDialogV8 triggers in-app APK download and all 4 main + 11 backup cards render cleanly on 360x740', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final transport = _UiFakeTransportV8();
    final ctrl = RemoteControllerV8(
      transport: transport,
      updateChecker: _FakeUpdateCheckerV8(
        nextUpdate: const AppUpdateInfoV8(
          versionCode: 10,
          versionName: '1.3.0',
          apkUrl: 'https://example.com/tv_remote_v9.apk',
          notes: 'ดาวน์โหลดในแอปได้แล้ว',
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
        home: RemoteScreenV8(controller: ctrl),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('dialog_update_v8')), findsOneWidget);
    expect(find.text('ดาวน์โหลดและติดตั้งเลย'), findsOneWidget);

    await tester.tap(find.byKey(const Key('btn_update_download_v8')));
    await tester.pumpAndSettle();
    expect(transport.downloadedUrls, equals(['https://example.com/tv_remote_v9.apk']));

    await tester.tap(find.byKey(const Key('btn_update_later_v8')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dialog_update_v8')), findsNothing);

    // All 4 main cards render official Image assets
    for (var i = 0; i < 4; i++) {
      final card = find.byKey(Key('btn_shortcut_v8_$i'));
      expect(card, findsOneWidget);
      expect(find.descendant(of: card, matching: find.byType(Image)), findsOneWidget);
    }

    await tester.ensureVisible(find.byKey(const Key('btn_shortcut_v8_0')));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const Key('btn_shortcut_v8_0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('btn_backup_app_v8_10')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
