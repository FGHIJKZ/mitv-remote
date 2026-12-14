import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tv_remote_app/protocol/discovery_parser.dart';
import 'package:tv_remote_app/protocol/ir_patterns.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/protocol/remote_codec_v4.dart';
import 'package:tv_remote_app/services/update_checker_v37.dart';
import 'package:tv_remote_app/state/remote_controller_v13.dart';
import 'package:tv_remote_app/theme/app_theme_v2.dart';
import 'package:tv_remote_app/ui/remote_screen_v20.dart';

class _UiFakeTransportV20 implements TvTransportV13 {
  final StreamController<TvSocketEventV13> _events = StreamController.broadcast();
  final StreamController<double> _progress = StreamController.broadcast();
  final StreamController<String> _hwKeys = StreamController.broadcast();
  final StreamController<String> _shares = StreamController.broadcast();
  final StreamController<Map<String, dynamic>> _sleepEvents = StreamController.broadcast();

  final List<(int keyCode, int direction)> sentKeys = [];
  final List<String> sentAppLinks = [];
  final List<int> setBacklights = [];
  final List<int> setVolumes = [];
  final List<bool> setPictureOffs = [];
  final List<String> setSoundPresets = [];
  bool boosted = false;
  int smartPlayPauseCalls = 0;
  int rebootCalls = 0;
  int shutdownCalls = 0;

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
        final kf = readProtoFields(keyMsg);
        final keyCode = kf[1]?.first.varint;
        final dir = kf[2]?.first.varint ?? RemoteDirectionV4.short;
        if (keyCode != null) sentKeys.add((keyCode, dir));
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
  Future<bool> adbAuthorize(String host) async => true;

  @override
  Future<bool> adbLaunchApp(String host, List<String> packages) async => false;

  @override
  Future<bool> adbOpenSettings(String host) async => false;

  @override
  Future<Map<String, dynamic>?> adbGetTvStatus(String host) async => {
        'backlight': 80,
        'blueLight': false,
        'pictureOff': false,
        'soundStyle': 1,
        'freeStorageMb': 9600,
        'freeRamMb': 650,
      };

  @override
  Future<bool> adbSetBacklight(String host, int value) async {
    setBacklights.add(value);
    return true;
  }

  @override
  Future<bool> adbSetVolume(String host, int value) async {
    setVolumes.add(value);
    return true;
  }

  @override
  Future<bool> adbSetPictureOff(String host, bool off) async {
    setPictureOffs.add(off);
    return true;
  }

  @override
  Future<bool> adbSetNightVisual(String host, int backlight, bool blueLight) async {
    setBacklights.add(backlight);
    return true;
  }

  @override
  Future<bool> adbSetSoundPreset(String host, String preset) async {
    setSoundPresets.add(preset);
    return true;
  }

  @override
  Future<Map<String, dynamic>?> adbBoostTv(String host) async {
    boosted = true;
    return {'freedStorageMb': 250, 'freeStorageMb': 9850, 'freeRamMb': 780};
  }

  @override
  Future<Map<String, dynamic>?> pickApkFile() async => null;

  @override
  Future<Map<String, dynamic>?> adbInstallApk(String host, String localPath) async =>
      {'ok': true, 'message': 'Success'};

  @override
  Future<bool> adbSmartPlayPause(String host) async {
    smartPlayPauseCalls++;
    return true;
  }

  @override
  Future<bool> adbRebootTv(String host) async {
    rebootCalls++;
    return true;
  }

  @override
  Future<bool> adbShutdownTv(String host) async {
    shutdownCalls++;
    return true;
  }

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
    'v20 removes D-Pad, supports rapid-tap Back & long-press OK hold, backlight, night, sound presets, and boost',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final transport = _UiFakeTransportV20();
      final ctrl = RemoteControllerV13(
        transport: transport,
        updateChecker: UpdateCheckerV37(fetcher: (_) async => null),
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
          home: RemoteScreenV20(controller: ctrl),
        ),
      );
      await tester.pumpAndSettle();

      // 1) D-Pad and mode toggle are completely removed; Control Center vertical capsules + pills present
      expect(find.byKey(const Key('btn_mode_dpad_v12')), findsNothing);
      expect(find.byKey(const Key('btn_mode_touchpad_v12')), findsNothing);
      expect(find.byKey(const Key('control_center_deck_v34')), findsOneWidget);
      expect(find.byKey(const Key('vol_cc_capsule_v34')), findsOneWidget);
      expect(find.byKey(const Key('brightness_cc_capsule_v34')), findsOneWidget);
      expect(find.byKey(const Key('dock_floating_glass_v25')), findsNothing);
      final touchpadFinder = find.byKey(const Key('touchpad_surface_v20'));
      expect(touchpadFinder, findsOneWidget);

      // Vertical layout spans full screen height with balanced touchpad proportion & compact Control Center deck
      expect(tester.getTopLeft(find.byKey(const Key('btn_power_v12'))).dy, lessThan(40));
      expect(tester.getBottomRight(find.byKey(const Key('btn_voice_v12'))).dy, greaterThan(740));
      expect(tester.getSize(touchpadFinder).height, inInclusiveRange(210, 252));
      expect(tester.getSize(find.byKey(const Key('control_center_deck_v34'))).height, equals(122));

      // Control Center vertical volume: tap top = +1 step, vertical drag = direct 1:1 adbSetVolume
      transport.sentKeys.clear();
      final volBox = tester.getRect(find.byKey(const Key('vol_cc_capsule_v34')));
      await tester.tapAt(Offset(volBox.center.dx, volBox.top + volBox.height * 0.2));
      await tester.pump();
      expect(transport.sentKeys, contains((RemoteKeyCodeV4.volumeUp, RemoteDirectionV4.short)));

      await tester.drag(find.byKey(const Key('vol_cc_capsule_v34')), const Offset(0, -40));
      await tester.pumpAndSettle();
      expect(transport.setVolumes, isNotEmpty);

      // Control Center vertical brightness tap sets backlight, Screen Off & Night Mode & Mute work directly
      final brightBox = tester.getRect(find.byKey(const Key('brightness_cc_capsule_v34')));
      await tester.tapAt(Offset(brightBox.center.dx, brightBox.top + brightBox.height * 0.5));
      await tester.pump();
      expect(transport.setBacklights, isNotEmpty);

      await tester.tap(find.byKey(const Key('chip_audio_only_v20')));
      await tester.pump();
      expect(transport.setPictureOffs, equals([true]));

      await tester.tap(find.byKey(const Key('chip_night_mode_v20')));
      await tester.pump();
      expect(transport.setBacklights, contains(35));
      expect(transport.setSoundPresets, contains('night'));

      transport.sentKeys.clear();
      await tester.tap(find.byKey(const Key('btn_mute_v12')));
      await tester.pump();
      expect(transport.sentKeys, contains((RemoteKeyCodeV4.volumeMute, RemoteDirectionV4.short)));

      // Play/Pause button triggers smart Play/Pause
      await tester.tap(find.byKey(const Key('btn_play_pause_v12')));
      await tester.pump();
      expect(transport.smartPlayPauseCalls, equals(1));

      // Long-pressing Power opens in-app PowerMenuSheetV31 and Reboot triggers adbRebootTv
      await tester.longPress(find.byKey(const Key('btn_power_v12')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sheet_power_menu_v31')), findsOneWidget);
      await tester.tap(find.byKey(const Key('btn_power_reboot_v31')));
      await tester.pumpAndSettle();
      expect(transport.rebootCalls, equals(1));

      // 2) Single tap -> OK after 220ms confirm window
      transport.sentKeys.clear();
      await tester.tap(touchpadFinder);
      await tester.pump(const Duration(milliseconds: 260));
      expect(transport.sentKeys, equals([(RemoteKeyCodeV4.dpadCenter, RemoteDirectionV4.short)]));

      // 3) Rapid 3 taps -> fires Back twice (2nd and 3rd tap) with ZERO accidental OK
      transport.sentKeys.clear();
      await tester.tap(touchpadFinder);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tap(touchpadFinder);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tap(touchpadFinder);
      await tester.pump(const Duration(milliseconds: 320));
      expect(
        transport.sentKeys,
        equals([
          (RemoteKeyCodeV4.back, RemoteDirectionV4.short),
          (RemoteKeyCodeV4.back, RemoteDirectionV4.short),
        ]),
      );

      // 4) Long-press on touchpad -> sends OK startLong then endLong on release
      transport.sentKeys.clear();
      final holdGesture = await tester.startGesture(tester.getCenter(touchpadFinder));
      await tester.pump(const Duration(milliseconds: 650));
      expect(transport.sentKeys, equals([(RemoteKeyCodeV4.dpadCenter, RemoteDirectionV4.startLong)]));
      await holdGesture.up();
      await tester.pump();
      expect(
        transport.sentKeys,
        equals([
          (RemoteKeyCodeV4.dpadCenter, RemoteDirectionV4.startLong),
          (RemoteKeyCodeV4.dpadCenter, RemoteDirectionV4.endLong),
        ]),
      );

      // 5) Open QuickTools -> verify pruned items are absent, sound presets, boost, theme switcher
      await tester.tap(find.byKey(const Key('btn_more_tools_v12')));
      await tester.pumpAndSettle();
      expect(find.text('CH -'), findsNothing);
      expect(find.text('CH +'), findsNothing);
      expect(find.text('โหมด Wi-Fi'), findsNothing);
      expect(find.byKey(const Key('switch_hw_vol_v12')), findsNothing);
      expect(find.byKey(const Key('btn_tv_input_v21')), findsNothing);
      expect(find.byKey(const Key('btn_paste_youtube_v12')), findsNothing);
      expect(find.byKey(const Key('btn_adb_authorize_v19')), findsNothing);
      expect(find.byKey(const Key('tv_status_pill_v20')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('chip_sound_cinema_v20')));
      await tester.tap(find.byKey(const Key('chip_sound_cinema_v20')));
      await tester.pump();
      expect(transport.setSoundPresets, contains('cinema'));

      await tester.ensureVisible(find.byKey(const Key('btn_boost_tv_v20')));
      await tester.tap(find.byKey(const Key('btn_boost_tv_v20')));
      await tester.pumpAndSettle();
      expect(transport.boosted, isTrue);

      // Verify 4-theme switcher transforms main screen UI (Graphite -> iOS capsule + floating dock)
      await tester.ensureVisible(find.byKey(const Key('btn_theme_graphite_v23')));
      await tester.tap(find.byKey(const Key('btn_theme_graphite_v23')));
      await tester.pumpAndSettle();
      expect(ctrl.themePreset, equals(AppThemePresetV23.graphite));
      expect(find.byKey(const Key('btn_install_apk_v23')), findsOneWidget);
      expect(find.byKey(const Key('btn_manage_cards_v23')), findsNothing);

      // 6) Close QuickTools -> verify Graphite main screen shows Control Center deck & floating glass dock
      Navigator.of(tester.element(find.byKey(const Key('tv_status_pill_v20')))).pop();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('control_center_deck_v34')), findsOneWidget);
      expect(find.byKey(const Key('dock_floating_glass_v25')), findsOneWidget);

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.getData') {
          return <String, dynamic>{'text': 'https://youtu.be/dQw4w9WgXcQ'};
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      await tester.tap(find.byKey(const Key('btn_keyboard_v12')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('btn_paste_and_send_v11')));
      await tester.pumpAndSettle();
      expect(transport.sentAppLinks, equals(['youtube://play?v=dQw4w9WgXcQ']));
    },
  );
}
