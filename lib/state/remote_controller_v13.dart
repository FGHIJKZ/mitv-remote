import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_shortcut_v2.dart';
import '../protocol/discovery_parser.dart';
import '../protocol/ir_patterns.dart';
import '../protocol/polo_codec.dart';
import '../protocol/proto_wire.dart';
import '../protocol/remote_codec_v4.dart';
import '../services/update_checker_v23.dart';
import '../services/youtube_link_parser_v14.dart';
import '../theme/app_theme_v2.dart';

enum ControlModeV13 { wifi, ir }

enum ConnectionStatusV13 { offline, scanning, pairing, connecting, connected }

enum SoundPresetV20 { standard, cinema, voice, music }

class TlsCertParamsV13 {
  const TlsCertParamsV13({
    required this.clientModulus,
    required this.clientExponent,
    required this.serverModulus,
    required this.serverExponent,
  });

  final Uint8List clientModulus;
  final Uint8List clientExponent;
  final Uint8List serverModulus;
  final Uint8List serverExponent;
}

class TvSocketEventV13 {
  const TvSocketEventV13({
    required this.channelId,
    required this.type,
    this.bytes,
    this.message,
  });

  final String channelId;
  final String type;
  final Uint8List? bytes;
  final String? message;
}

abstract interface class TvTransportV13 {
  bool get nativeHandlesPing;
  Stream<TvSocketEventV13> get socketEvents;
  Stream<double> get updateDownloadProgressStream;
  Stream<String> get hardwareKeyEvents;
  Stream<String> get sharedTextEvents;
  Stream<Map<String, dynamic>> get sleepTimerEvents;
  Future<bool> startNativeSleepTimer(int seconds);
  Future<void> cancelNativeSleepTimer();
  Future<int> getNativeSleepTimerRemaining();
  Future<String?> getInitialSharedText();
  Future<void> setInterceptVolumeKeys(bool enabled);
  Future<String> downloadAndInstallApk(String url);
  Future<String?> recognizeSpeech({String prompt = 'พูดคำสั่งหรือคำค้นหาสำหรับทีวี...'});
  Future<List<TvDevice>> scanWifiTvs();
  Future<bool> hasIrEmitter();
  Future<void> transmitIr(IrPattern pattern);
  Future<void> openUrl(String url);
  Future<void> connectSocket(String channelId, String host, int port);
  Future<void> sendBytes(String channelId, Uint8List bytes);
  Future<void> closeSocket(String channelId);
  Future<TlsCertParamsV13> getCertParams(String channelId);
  Future<bool> adbAuthorize(String host);
  Future<bool> adbLaunchApp(String host, List<String> packages);
  Future<bool> adbOpenSettings(String host);
  Future<Map<String, dynamic>?> adbGetTvStatus(String host);
  Future<bool> adbSetBacklight(String host, int value);
  Future<bool> adbSetPictureOff(String host, bool off);
  Future<bool> adbSetNightVisual(String host, int backlight, bool blueLight);
  Future<bool> adbSetSoundPreset(String host, String preset);
  Future<Map<String, dynamic>?> adbBoostTv(String host);
  Future<Map<String, dynamic>?> pickApkFile();
  Future<String?> pickImageFile();
  Future<Map<String, dynamic>?> adbInstallApk(String host, String localPath);
  Future<List<String>> adbListInstalledApps(String host);
  Future<Map<String, dynamic>?> adbFetchAppIcon(String host, String packageName);
}

class MethodChannelTvTransportV13 implements TvTransportV13 {
  static const _tlsMethod = MethodChannel('tv_remote/tls');
  static const _tlsEvents = EventChannel('tv_remote/tls_events');
  static const _discovery = MethodChannel('tv_remote/discovery');
  static const _ir = MethodChannel('tv_remote/ir');
  static const _system = MethodChannel('tv_remote/system');
  static const _voiceMethod = MethodChannel('tv_remote/voice');
  static const _updaterMethod = MethodChannel('tv_remote/updater');
  static const _updaterEvents = EventChannel('tv_remote/updater_progress');
  static const _hwKeyEvents = EventChannel('tv_remote/hw_keys');
  static const _shareEvents = EventChannel('tv_remote/share');
  static const _sleepTimerMethod = MethodChannel('tv_remote/sleep_timer');
  static const _sleepTimerEvents = EventChannel('tv_remote/sleep_timer_events');
  static const _adbMethod = MethodChannel('tv_remote/adb');

  Stream<TvSocketEventV13>? _cachedEvents;
  Stream<double>? _cachedUpdateProgress;
  Stream<String>? _cachedHwKeys;
  Stream<String>? _cachedSharedTexts;
  Stream<Map<String, dynamic>>? _cachedSleepTimerEvents;

  @override
  bool get nativeHandlesPing => true;

  @override
  Stream<Map<String, dynamic>> get sleepTimerEvents {
    _cachedSleepTimerEvents ??= _sleepTimerEvents
        .receiveBroadcastStream()
        .where((e) => e is Map)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .asBroadcastStream();
    return _cachedSleepTimerEvents!;
  }

  @override
  Future<bool> startNativeSleepTimer(int seconds) async {
    try {
      return (await _sleepTimerMethod.invokeMethod<bool>('start', {'seconds': seconds})) ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> cancelNativeSleepTimer() async {
    try {
      await _sleepTimerMethod.invokeMethod<bool>('cancel');
    } catch (_) {}
  }

  @override
  Future<int> getNativeSleepTimerRemaining() async {
    try {
      return (await _sleepTimerMethod.invokeMethod<int>('getRemaining')) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  @override
  Stream<String> get hardwareKeyEvents {
    _cachedHwKeys ??= _hwKeyEvents
        .receiveBroadcastStream()
        .where((e) => e is String)
        .cast<String>()
        .asBroadcastStream();
    return _cachedHwKeys!;
  }

  @override
  Stream<String> get sharedTextEvents {
    _cachedSharedTexts ??= _shareEvents
        .receiveBroadcastStream()
        .where((e) => e is String)
        .cast<String>()
        .asBroadcastStream();
    return _cachedSharedTexts!;
  }

  @override
  Future<String?> getInitialSharedText() async {
    try {
      return await _system.invokeMethod<String>('getInitialSharedText');
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> setInterceptVolumeKeys(bool enabled) async {
    try {
      await _system.invokeMethod<bool>('setInterceptVolumeKeys', {'enabled': enabled});
    } catch (_) {}
  }

  @override
  Stream<double> get updateDownloadProgressStream {
    _cachedUpdateProgress ??= _updaterEvents
        .receiveBroadcastStream()
        .map((event) {
          if (event is Map) {
            final p = event['progress'];
            if (p is num) return p.toDouble().clamp(0.0, 1.0);
          }
          return 0.0;
        })
        .asBroadcastStream();
    return _cachedUpdateProgress!;
  }

  @override
  Future<String> downloadAndInstallApk(String url) async =>
      (await _updaterMethod.invokeMethod<String>('downloadAndInstall', {'url': url})) ?? 'ERROR';

  @override
  Future<String?> recognizeSpeech({String prompt = 'พูดคำสั่งหรือคำค้นหาสำหรับทีวี...'}) async =>
      await _voiceMethod.invokeMethod<String>('recognizeSpeech', {'prompt': prompt});

  @override
  Stream<TvSocketEventV13> get socketEvents {
    _cachedEvents ??= _tlsEvents.receiveBroadcastStream().map((event) {
      final map = Map<Object?, Object?>.from(event as Map);
      return TvSocketEventV13(
        channelId: map['channelId'] as String? ?? '',
        type: map['type'] as String? ?? '',
        bytes: map['bytes'] as Uint8List?,
        message: map['message'] as String?,
      );
    }).asBroadcastStream();
    return _cachedEvents!;
  }

  @override
  Future<List<TvDevice>> scanWifiTvs() async {
    final rawList = await _discovery.invokeMethod<List<dynamic>>('scan') ?? const [];
    final parsed = <TvDevice>[];
    for (final item in rawList) {
      final map = Map<Object?, Object?>.from(item as Map);
      final ip = map['ip'] as String? ?? '';
      if (ip.isEmpty) continue;
      final xml = map['xml'] as String?;
      final ssdpRaw = map['ssdpRaw'] as String?;
      final supportsAtv = map['supportsAndroidTvRemote'] as bool? ?? false;
      final nsdName = map['name'] as String?;
      final dial = xml != null ? parseDialDeviceXml(xml) : const DialDeviceInfo();
      final ssdp = ssdpRaw != null ? parseSsdpResponse(ssdpRaw, ip) : null;

      final isGateway = (ssdp?.location?.contains('gatedesc.xml') ?? false) && !supportsAtv;
      final likelyTv = !isGateway &&
          (supportsAtv ||
              dial.friendlyName != null ||
              (ssdp?.server?.toLowerCase().contains('chromecast') ?? false));

      parsed.add(
        TvDevice(
          ip: ip,
          name: dial.friendlyName ?? nsdName ?? ip,
          manufacturer: dial.manufacturer,
          model: dial.modelName,
          supportsAndroidTvRemote: supportsAtv,
          isLikelyTv: likelyTv,
        ),
      );
    }
    return mergeDiscoveredDevices(parsed);
  }

  @override
  Future<bool> hasIrEmitter() async =>
      (await _ir.invokeMethod<bool>('hasIrEmitter')) ?? false;

  @override
  Future<void> transmitIr(IrPattern pattern) async {
    await _ir.invokeMethod<bool>('transmit', {
      'frequency': pattern.frequencyHz,
      'pattern': pattern.timingsUs,
    });
  }

  @override
  Future<void> openUrl(String url) async {
    await _system.invokeMethod<bool>('openUrl', {'url': url});
  }

  @override
  Future<void> connectSocket(String channelId, String host, int port) async {
    await _tlsMethod.invokeMethod<bool>('connect', {
      'channelId': channelId,
      'host': host,
      'port': port,
    });
  }

  @override
  Future<void> sendBytes(String channelId, Uint8List bytes) async {
    await _tlsMethod.invokeMethod<void>('send', {
      'channelId': channelId,
      'bytes': bytes,
    });
  }

  @override
  Future<void> closeSocket(String channelId) async {
    await _tlsMethod.invokeMethod<void>('close', {'channelId': channelId});
  }

  @override
  Future<TlsCertParamsV13> getCertParams(String channelId) async {
    final res = Map<Object?, Object?>.from(
      (await _tlsMethod.invokeMethod<Map<Object?, Object?>>('getCertParams', {
        'channelId': channelId,
      }))!,
    );
    return TlsCertParamsV13(
      clientModulus: res['clientModulus'] as Uint8List,
      clientExponent: res['clientExponent'] as Uint8List,
      serverModulus: res['serverModulus'] as Uint8List,
      serverExponent: res['serverExponent'] as Uint8List,
    );
  }

  @override
  Future<bool> adbAuthorize(String host) async {
    try {
      return (await _adbMethod.invokeMethod<bool>('authorize', {'host': host})) ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> adbLaunchApp(String host, List<String> packages) async {
    try {
      return (await _adbMethod.invokeMethod<bool>('launchApp', {
            'host': host,
            'packages': packages,
          })) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> adbOpenSettings(String host) async {
    try {
      return (await _adbMethod.invokeMethod<bool>('openSettings', {'host': host})) ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Map<String, dynamic>?> adbGetTvStatus(String host) async {
    try {
      final raw = await _adbMethod.invokeMethod<Map<Object?, Object?>>('getTvStatus', {'host': host});
      if (raw == null) return null;
      return Map<String, dynamic>.from(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> adbSetBacklight(String host, int value) async {
    try {
      return (await _adbMethod.invokeMethod<bool>('setBacklight', {
            'host': host,
            'value': value.clamp(0, 100),
          })) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> adbSetPictureOff(String host, bool off) async {
    try {
      return (await _adbMethod.invokeMethod<bool>('setPictureOff', {
            'host': host,
            'off': off,
          })) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> adbSetNightVisual(String host, int backlight, bool blueLight) async {
    try {
      return (await _adbMethod.invokeMethod<bool>('setNightVisual', {
            'host': host,
            'backlight': backlight.clamp(0, 100),
            'blueLight': blueLight,
          })) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> adbSetSoundPreset(String host, String preset) async {
    try {
      return (await _adbMethod.invokeMethod<bool>('setSoundPreset', {
            'host': host,
            'preset': preset,
          })) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Map<String, dynamic>?> adbBoostTv(String host) async {
    try {
      final raw = await _adbMethod.invokeMethod<Map<Object?, Object?>>('boostTv', {'host': host});
      if (raw == null) return null;
      return Map<String, dynamic>.from(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Map<String, dynamic>?> pickApkFile() async {
    try {
      final raw = await _system.invokeMethod<Map<Object?, Object?>>('pickApkFile');
      if (raw == null) return null;
      return Map<String, dynamic>.from(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String?> pickImageFile() async {
    try {
      return await _system.invokeMethod<String>('pickImageFile');
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Map<String, dynamic>?> adbInstallApk(String host, String localPath) async {
    try {
      final raw = await _adbMethod.invokeMethod<Map<Object?, Object?>>('installApk', {
        'host': host,
        'localPath': localPath,
      });
      if (raw == null) return null;
      return Map<String, dynamic>.from(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<String>> adbListInstalledApps(String host) async {
    try {
      final raw = await _adbMethod.invokeMethod<List<dynamic>>('listInstalledApps', {'host': host});
      if (raw == null) return const [];
      return raw.whereType<String>().toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<Map<String, dynamic>?> adbFetchAppIcon(String host, String packageName) async {
    try {
      final raw = await _adbMethod.invokeMethod<Map<Object?, Object?>>('fetchAppIcon', {
        'host': host,
        'packageName': packageName,
      });
      if (raw == null) return null;
      return Map<String, dynamic>.from(raw);
    } catch (_) {
      return null;
    }
  }
}

class RemoteControllerV13 extends ChangeNotifier {
  RemoteControllerV13({
    TvTransportV13? transport,
    UpdateCheckerV23? updateChecker,
    this.reconnectBaseDelay = const Duration(milliseconds: 1500),
    this.watchdogTimeout = const Duration(seconds: 60),
  })  : _transport = transport ?? MethodChannelTvTransportV13(),
        _updateChecker = updateChecker ?? UpdateCheckerV23();

  static const _prefSavedTv = 'saved_tv_device_v3';
  static const _prefPairedIps = 'paired_tv_ips_v3';
  static const _prefShortcuts = 'app_shortcuts_v3';
  static const _prefAutoSoundTune = 'auto_sound_tune_v20';
  static const _prefThemePreset = 'theme_preset_v23';
  static const String _pairingChannel = 'pairing';
  static const String _remoteChannel = 'remote';

  final TvTransportV13 _transport;
  final UpdateCheckerV23 _updateChecker;
  final Duration reconnectBaseDelay;
  final Duration watchdogTimeout;

  StreamSubscription<TvSocketEventV13>? _socketSub;
  StreamSubscription<double>? _updateProgressSub;
  StreamSubscription<String>? _hwKeySub;
  StreamSubscription<String>? _shareSub;
  StreamSubscription<Map<String, dynamic>>? _sleepTimerEventSub;
  String? _pendingSharedYoutubeUrl;
  Future<bool>? _connectInFlight;
  final FrameSplitter _pairingSplitter = FrameSplitter();
  final FrameSplitter _remoteSplitter = FrameSplitter();

  Completer<void>? _pairingPromptCompleter;
  Completer<void>? _pairingDoneCompleter;
  Completer<void>? _remoteReadyCompleter;
  Timer? _reconnectTimer;
  Timer? _watchdogTimer;
  Timer? _sleepTimer;
  int _reconnectAttempt = 0;
  bool _manualDisconnect = false;
  bool _wasTvOffOrOffline = false;
  bool _disposed = false;
  bool isVoiceListening = false;

  List<TvDevice> discoveredTvs = const [];
  TvDevice? activeTv;
  Set<String> pairedIps = {};
  List<AppShortcutV2> shortcuts = AppShortcutV2.defaultTwelve();

  ControlModeV13 controlMode = ControlModeV13.wifi;
  ConnectionStatusV13 status = ConnectionStatusV13.offline;
  bool hasIr = false;
  bool isScanning = false;
  bool isTvOn = false;
  String? thaiStatusNotice;
  String? errorMessage;

  AppUpdateInfoV23? availableUpdate;
  bool isBoostingTv = false;
  bool isInstallingApk = false;
  bool isLoadingTvApps = false;
  List<String> tvInstalledPackages = const [];
  AppThemePresetV23 themePreset = AppThemePresetV23.midnight;
  bool isCheckingUpdate = false;
  bool isDownloadingUpdate = false;
  double updateDownloadProgress = 0.0;
  String? updateDownloadError;
  bool autoSoundTuneEnabled = false;
  bool nightModeEnabled = false;
  bool audioOnlyEnabled = false;
  SoundPresetV20 soundPreset = SoundPresetV20.standard;
  int? tvBacklight;
  int? tvFreeStorageMb;
  int? tvFreeRamMb;
  int _savedBacklightBeforeNightOrAudio = 100;
  String? _lastAutoTunedPackage;
  Duration? sleepTimerRemaining;

  String? get sleepTimerFormatted {
    final rem = sleepTimerRemaining;
    if (rem == null) return null;
    final totalSecs = rem.inSeconds.clamp(0, 86400 * 7);
    final h = totalSecs ~/ 3600;
    final m = (totalSecs % 3600) ~/ 60;
    final s = totalSecs % 60;
    String two(int n) => n.toString().padLeft(2, '0');
    return h > 0 ? '${two(h)}:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
  }

  int? volumeLevel;
  int? volumeMax;
  bool volumeMuted = false;
  String? currentAppPackage;

  int _activeFeatures = RemoteFeatureV4.defaultClientMask;
  int _imeCounter = 0;
  int _imeFieldCounter = 0;
  bool _hasImeCounter = false;
  bool _hasImeFieldCounter = false;

  String get connectionBadgeThai => switch (status) {
        ConnectionStatusV13.connected => isTvOn ? 'ออนไลน์' : 'ทีวีปิดอยู่',
        ConnectionStatusV13.connecting || ConnectionStatusV13.scanning => 'กำลังต่อ',
        ConnectionStatusV13.pairing => 'กำลังจับคู่',
        ConnectionStatusV13.offline => 'ออฟไลน์',
      };

  String get currentAppTitle => AppShortcutV2.friendlyAppName(currentAppPackage);

  Future<void> init() async {
    _socketSub = _transport.socketEvents.listen(_onSocketEvent);
    _updateProgressSub = _transport.updateDownloadProgressStream.listen((progress) {
      if (_disposed || !isDownloadingUpdate) return;
      updateDownloadProgress = progress;
      notifyListeners();
    });
    _hwKeySub = _transport.hardwareKeyEvents.listen(_onHardwareKeyEvent);
    _shareSub = _transport.sharedTextEvents.listen((text) {
      unawaited(handleSharedText(text));
    });
    _sleepTimerEventSub = _transport.sleepTimerEvents.listen(_onNativeSleepTimerEvent);
    final nativeRemaining = await _transport.getNativeSleepTimerRemaining();
    if (nativeRemaining > 0) {
      sleepTimerRemaining = Duration(seconds: nativeRemaining);
    }
    hasIr = await _transport.hasIrEmitter();

    final prefs = await SharedPreferences.getInstance();
    shortcuts = AppShortcutV2.decodeList(prefs.getString(_prefShortcuts));
    pairedIps = (prefs.getStringList(_prefPairedIps) ?? const []).toSet();
    autoSoundTuneEnabled = prefs.getBool(_prefAutoSoundTune) ?? false;
    themePreset = AppThemePresetV23.fromName(prefs.getString(_prefThemePreset));
    unawaited(_transport.setInterceptVolumeKeys(true));

    final rawTv = prefs.getString(_prefSavedTv);
    if (rawTv != null) {
      try {
        activeTv = TvDevice.fromJson(jsonDecode(rawTv) as Map<String, dynamic>);
        discoveredTvs = [activeTv!];
      } catch (_) {}
    }
    notifyListeners();

    unawaited(checkForUpdates(silent: true));

    final initialShare = await _transport.getInitialSharedText();
    if (initialShare != null && initialShare.trim().isNotEmpty) {
      unawaited(handleSharedText(initialShare));
    }

    if (activeTv != null && pairedIps.contains(activeTv!.ip)) {
      unawaited(connectRemote(activeTv!));
    }
  }

  Future<void> checkForUpdates({bool silent = false}) async {
    if (isCheckingUpdate) return;
    isCheckingUpdate = true;
    if (!silent) notifyListeners();
    try {
      final info = await _updateChecker.checkForUpdate();
      availableUpdate = info;
      if (!silent && info == null) {
        thaiStatusNotice = 'แอปเป็นเวอร์ชั่นล่าสุดแล้ว (${UpdateCheckerV23.currentVersionName})';
      }
    } finally {
      isCheckingUpdate = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> downloadAndInstallUpdate() async {
    final update = availableUpdate;
    if (update == null || isDownloadingUpdate) return;
    isDownloadingUpdate = true;
    updateDownloadProgress = 0.0;
    updateDownloadError = null;
    notifyListeners();
    try {
      final res = await _transport.downloadAndInstallApk(update.apkUrl);
      if (res == 'NEED_PERMISSION') {
        updateDownloadError = 'กรุณากดอนุญาต "ติดตั้งแอปที่ไม่รู้จัก" แล้วกดดาวน์โหลดอีกครั้ง';
      } else {
        updateDownloadProgress = 1.0;
      }
    } catch (_) {
      updateDownloadError = 'ดาวน์โหลดอัปเดตไม่สำเร็จ กรุณาตรวจสอบอินเทอร์เน็ตแล้วลองใหม่';
    } finally {
      isDownloadingUpdate = false;
      if (!_disposed) notifyListeners();
    }
  }

  void dismissUpdateBanner() {
    availableUpdate = null;
    updateDownloadError = null;
    notifyListeners();
  }

  Future<void> scanWifi() async {
    isScanning = true;
    errorMessage = null;
    thaiStatusNotice = 'กำลังค้นหาทีวีในวง Wi-Fi เดียวกัน...';
    if (status == ConnectionStatusV13.offline) {
      status = ConnectionStatusV13.scanning;
    }
    notifyListeners();
    try {
      discoveredTvs = await _transport.scanWifiTvs();
      if (activeTv != null && !discoveredTvs.any((d) => d.ip == activeTv!.ip)) {
        discoveredTvs = [activeTv!, ...discoveredTvs];
      }
      if (activeTv == null && discoveredTvs.isNotEmpty) {
        activeTv = discoveredTvs.first;
      }
      thaiStatusNotice = discoveredTvs.isEmpty
          ? 'ยังไม่พบทีวีในวง Wi-Fi ลองเช็กว่าทีวีและมือถือต่อ Wi-Fi เดียวกัน'
          : null;
    } catch (_) {
      errorMessage = 'สแกน Wi-Fi ไม่สำเร็จ กรุณาลองใหม่อีกครั้ง';
    } finally {
      isScanning = false;
      if (status == ConnectionStatusV13.scanning) {
        status = ConnectionStatusV13.offline;
      }
      notifyListeners();
    }
  }

  Future<void> selectTv(TvDevice device) async {
    activeTv = device;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefSavedTv, jsonEncode(device.toJson()));
    notifyListeners();
    if (pairedIps.contains(device.ip)) {
      await connectRemote(device);
    }
  }

  bool isPaired(String ip) => pairedIps.contains(ip);

  Future<bool> startPairing(TvDevice device) async {
    _cancelReconnect();
    _cancelWatchdog();
    _sleepTimer?.cancel();
    _manualDisconnect = false;
    activeTv = device;
    errorMessage = null;
    thaiStatusNotice = 'กำลังส่งคำขอจับคู่ไปที่ ${device.displayName}...';
    status = ConnectionStatusV13.pairing;
    _pairingSplitter.clear();
    notifyListeners();

    try {
      await _transport.connectSocket(_pairingChannel, device.ip, 6467);
      _pairingPromptCompleter = Completer<void>();
      final req = frameMessage(PoloCodec.encodePairingRequest(clientName: 'รีโมท Poco F5'));
      await _transport.sendBytes(_pairingChannel, req);
      await _pairingPromptCompleter!.future.timeout(const Duration(seconds: 10));
      thaiStatusNotice = 'กรุณากรอกรหัส 6 หลัก (0-9, A-F) ที่แสดงบนจอทีวี';
      notifyListeners();
      return true;
    } catch (_) {
      errorMessage = 'เริ่มจับคู่ไม่สำเร็จ กรุณาเช็กว่าทีวีเปิดอยู่และอยู่ Wi-Fi เดียวกัน';
      status = ConnectionStatusV13.offline;
      thaiStatusNotice = null;
      await _transport.closeSocket(_pairingChannel);
      notifyListeners();
      return false;
    }
  }

  Future<bool> submitPairingPin(String pin) async {
    final tv = activeTv;
    if (tv == null) return false;
    errorMessage = null;
    notifyListeners();

    try {
      final certs = await _transport.getCertParams(_pairingChannel);
      final secret = PoloCodec.computeAndValidateSecret(
        clientModulus: certs.clientModulus,
        clientExponent: certs.clientExponent,
        serverModulus: certs.serverModulus,
        serverExponent: certs.serverExponent,
        pinCode: pin,
      );
      _pairingDoneCompleter = Completer<void>();
      await _transport.sendBytes(_pairingChannel, frameMessage(PoloCodec.encodeSecret(secret)));
      await _pairingDoneCompleter!.future.timeout(const Duration(seconds: 10));

      await _transport.closeSocket(_pairingChannel);
      pairedIps.add(tv.ip);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefPairedIps, pairedIps.toList());
      await prefs.setString(_prefSavedTv, jsonEncode(tv.toJson()));
      await connectRemote(tv);
      return true;
    } catch (e) {
      if (e is PoloPinMismatchException || e is FormatException) {
        errorMessage = 'รหัส 6 หลักไม่ถูกต้อง กรุณาตรวจตัวเลข/ตัวอักษร A-F บนจอทีวีอีกครั้ง';
      } else {
        errorMessage = 'ยืนยันรหัสจับคู่ไม่สำเร็จ หรือหมดเวลาเชื่อมต่อ';
      }
      notifyListeners();
      return false;
    }
  }

  Future<void> cancelPairing() async {
    await _transport.closeSocket(_pairingChannel);
    if (status == ConnectionStatusV13.pairing) {
      status = ConnectionStatusV13.offline;
      thaiStatusNotice = null;
      notifyListeners();
    }
  }

  Future<bool> connectRemote(TvDevice device, {bool isAutoReconnect = false}) {
    final inFlight = _connectInFlight;
    if (inFlight != null && activeTv?.ip == device.ip) {
      return inFlight;
    }
    final future = _connectRemoteInternal(device, isAutoReconnect: isAutoReconnect);
    _connectInFlight = future;
    future.whenComplete(() {
      if (_connectInFlight == future) _connectInFlight = null;
    });
    return future;
  }

  Future<bool> _connectRemoteInternal(TvDevice device, {bool isAutoReconnect = false}) async {
    _cancelReconnect();
    _manualDisconnect = false;
    activeTv = device;
    if (!isAutoReconnect) {
      _reconnectAttempt = 0;
      errorMessage = null;
      status = ConnectionStatusV13.connecting;
      thaiStatusNotice = 'กำลังต่อกับ ${device.displayName}...';
      notifyListeners();
    }
    _remoteSplitter.clear();
    _imeCounter = 0;
    _imeFieldCounter = 0;
    _hasImeCounter = false;
    _hasImeFieldCounter = false;

    try {
      _remoteReadyCompleter = Completer<void>();
      await _transport.connectSocket(_remoteChannel, device.ip, 6466);
      await _remoteReadyCompleter!.future.timeout(const Duration(seconds: 10));
      _reconnectAttempt = 0;
      status = ConnectionStatusV13.connected;
      _resetWatchdog();
      _applyTvStateTransition();
      notifyListeners();
      return true;
    } catch (_) {
      _cancelWatchdog();
      status = ConnectionStatusV13.offline;
      isTvOn = false;
      _onTvUnavailable('ไม่สามารถเชื่อมต่อทีวีได้ (ทีวีอาจปิดอยู่)');
      _scheduleReconnectIfPaired();
      notifyListeners();
      return false;
    }
  }

  void _onHardwareKeyEvent(String key) {
    if (_disposed) return;
    if (key == 'volumeUp') {
      unawaited(sendKey(RemoteKeyCodeV4.volumeUp, irFallback: IrAction.volumeUp));
    } else if (key == 'volumeDown') {
      unawaited(sendKey(RemoteKeyCodeV4.volumeDown, irFallback: IrAction.volumeDown));
    }
  }

  void _onNativeSleepTimerEvent(Map<String, dynamic> event) {
    if (_disposed) return;
    final type = event['type'] as String?;
    if (type == 'tick') {
      final rem = (event['remaining'] as num?)?.toInt() ?? 0;
      if (rem > 0) {
        _sleepTimer?.cancel();
        _sleepTimer = null;
        sleepTimerRemaining = Duration(seconds: rem);
        notifyListeners();
      }
    } else if (type == 'cancelled') {
      _sleepTimer?.cancel();
      _sleepTimer = null;
      if (sleepTimerRemaining != null) {
        sleepTimerRemaining = null;
        thaiStatusNotice = 'ยกเลิกการตั้งเวลาปิดทีวีแล้ว';
        notifyListeners();
      }
    } else if (type == 'expired') {
      _sleepTimer?.cancel();
      _sleepTimer = null;
      sleepTimerRemaining = null;
      thaiStatusNotice = 'ครบเวลาตั้งปิดทีวีแล้ว ส่งคำสั่งปิดทีวีเรียบร้อย';
      notifyListeners();
      unawaited(sendKey(RemoteKeyCodeV4.power, irFallback: IrAction.power));
    }
  }

  void startSleepTimer(Duration duration) {
    if (duration <= Duration.zero) return;
    _sleepTimer?.cancel();
    sleepTimerRemaining = duration;
    thaiStatusNotice = 'ตั้งเวลาปิดทีวีใน $sleepTimerFormatted แล้ว';
    notifyListeners();

    unawaited(
      _transport.startNativeSleepTimer(duration.inSeconds).then((startedNative) {
        if (_disposed || sleepTimerRemaining == null || startedNative) return;
        _startLocalSleepTimerFallback();
      }),
    );
  }

  void _startLocalSleepTimerFallback() {
    _sleepTimer?.cancel();
    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_disposed) {
        timer.cancel();
        return;
      }
      final current = sleepTimerRemaining;
      if (current == null || current.inSeconds <= 1) {
        timer.cancel();
        _sleepTimer = null;
        sleepTimerRemaining = null;
        thaiStatusNotice = 'ครบเวลาตั้งปิดทีวีแล้ว ส่งคำสั่งปิดทีวีเรียบร้อย';
        notifyListeners();
        unawaited(sendKey(RemoteKeyCodeV4.power, irFallback: IrAction.power));
        return;
      }
      sleepTimerRemaining = Duration(seconds: current.inSeconds - 1);
      notifyListeners();
    });
  }

  void cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    unawaited(_transport.cancelNativeSleepTimer());
    if (sleepTimerRemaining != null) {
      sleepTimerRemaining = null;
      thaiStatusNotice = 'ยกเลิกการตั้งเวลาปิดทีวีแล้ว';
      notifyListeners();
    }
  }

  Future<void> sendKey(
    int keyCode, {
    IrAction? irFallback,
    int direction = RemoteDirectionV4.short,
  }) async {
    if (controlMode == ControlModeV13.ir) {
      if (irFallback != null) {
        await sendIr(irFallback);
      } else {
        errorMessage = 'ปุ่มนี้ใช้ได้เฉพาะโหมด Wi-Fi';
        notifyListeners();
      }
      return;
    }

    if (status != ConnectionStatusV13.connected) {
      if (activeTv != null && pairedIps.contains(activeTv!.ip)) {
        final ok = await connectRemote(activeTv!);
        if (!ok) return;
      } else {
        errorMessage = 'ยังไม่ได้จับคู่ทีวี กรุณากด "เริ่มจับคู่" ก่อนใช้งาน';
        notifyListeners();
        return;
      }
    }

    try {
      final bytes = frameMessage(RemoteCodecV4.encodeKeyInject(keyCode, direction: direction));
      await _transport.sendBytes(_remoteChannel, bytes);
    } catch (_) {
      _cancelWatchdog();
      status = ConnectionStatusV13.offline;
      isTvOn = false;
      _onTvUnavailable('การเชื่อมต่อทีวีหลุด');
      _scheduleReconnectIfPaired();
      notifyListeners();
    }
  }

  Future<void> sendIr(IrAction action) async {
    if (!hasIr) {
      errorMessage = 'เครื่องนี้ไม่รองรับตัวส่งสัญญาณอินฟราเรด (IR)';
      notifyListeners();
      return;
    }
    try {
      await _transport.transmitIr(IrPatterns.xiaomiTv(action));
    } catch (_) {
      errorMessage = 'ส่งสัญญาณอินฟราเรดไม่สำเร็จ';
      notifyListeners();
    }
  }

  Future<void> refreshTvStatus() async {
    final tv = activeTv;
    if (tv == null) return;
    final res = await _transport.adbGetTvStatus(tv.ip);
    if (_disposed || res == null) return;
    final bl = (res['backlight'] as num?)?.toInt();
    final blue = res['blueLight'] as bool? ?? false;
    final pictureOff = res['pictureOff'] as bool? ?? false;
    final ss = (res['soundStyle'] as num?)?.toInt();
    tvBacklight = bl ?? tvBacklight;
    tvFreeStorageMb = (res['freeStorageMb'] as num?)?.toInt() ?? tvFreeStorageMb;
    tvFreeRamMb = (res['freeRamMb'] as num?)?.toInt() ?? tvFreeRamMb;
    audioOnlyEnabled = pictureOff;
    nightModeEnabled = blue && (bl != null && bl > 0 && bl <= 45);
    if (ss != null) {
      soundPreset = switch (ss) {
        2 => SoundPresetV20.cinema,
        3 => SoundPresetV20.voice,
        4 => SoundPresetV20.music,
        _ => SoundPresetV20.standard,
      };
    }
    notifyListeners();
  }

  Future<bool> setTvBacklight(int value) async {
    final tv = activeTv;
    if (tv == null) {
      errorMessage = 'กรุณาเชื่อมต่อทีวีก่อนปรับความสว่าง';
      notifyListeners();
      return false;
    }
    final clamped = value.clamp(0, 100);
    final wasOff = audioOnlyEnabled;
    tvBacklight = clamped;
    audioOnlyEnabled = false;
    if (clamped > 45) nightModeEnabled = false;
    notifyListeners();
    if (wasOff) {
      await _transport.adbSetPictureOff(tv.ip, false);
    }
    final ok = await _transport.adbSetBacklight(tv.ip, clamped);
    if (_disposed) return ok;
    if (!ok) {
      errorMessage = 'ปรับแสงไม่สำเร็จ กรุณาเชื่อมต่อ ADB (พอร์ต 5555) ก่อน';
      notifyListeners();
    }
    return ok;
  }

  Future<bool> toggleNightMode() async {
    final tv = activeTv;
    if (tv == null) {
      errorMessage = 'กรุณาเชื่อมต่อทีวีก่อนเปิดโหมดกลางคืน';
      notifyListeners();
      return false;
    }
    final turningOn = !nightModeEnabled;
    if (turningOn) {
      if ((tvBacklight ?? 100) > 40) {
        _savedBacklightBeforeNightOrAudio = tvBacklight ?? 100;
      }
      final wasOff = audioOnlyEnabled;
      nightModeEnabled = true;
      audioOnlyEnabled = false;
      tvBacklight = 35;
      notifyListeners();
      if (wasOff) {
        await _transport.adbSetPictureOff(tv.ip, false);
      }
      final vOk = await _transport.adbSetNightVisual(tv.ip, 35, true);
      final sOk = await _transport.adbSetSoundPreset(tv.ip, 'night');
      if (_disposed) return vOk && sOk;
      if (vOk) {
        thaiStatusNotice = 'เปิดโหมดกลางคืนแล้ว (แสง 35% + ลดแสงสีฟ้า + เสียงพูดชัดไม่สะดุ้ง)';
      } else {
        nightModeEnabled = false;
        errorMessage = 'เปิดโหมดกลางคืนไม่สำเร็จ กรุณาเชื่อมต่อ ADB (พอร์ต 5555) ก่อน';
      }
      notifyListeners();
      return vOk;
    } else {
      final restore = _savedBacklightBeforeNightOrAudio.clamp(40, 100);
      nightModeEnabled = false;
      tvBacklight = restore;
      notifyListeners();
      final vOk = await _transport.adbSetNightVisual(tv.ip, restore, false);
      await _transport.adbSetSoundPreset(tv.ip, soundPreset.name);
      if (!_disposed) {
        thaiStatusNotice = 'ปิดโหมดกลางคืนแล้ว (คืนแสง $restore%)';
        notifyListeners();
      }
      return vOk;
    }
  }

  Future<bool> toggleAudioOnly() async {
    final tv = activeTv;
    if (tv == null) {
      errorMessage = 'กรุณาเชื่อมต่อทีวีก่อนดับหน้าจอ';
      notifyListeners();
      return false;
    }
    final turningOffPanel = !audioOnlyEnabled;
    audioOnlyEnabled = turningOffPanel;
    notifyListeners();
    final ok = await _transport.adbSetPictureOff(tv.ip, turningOffPanel);
    if (_disposed) return ok;
    if (ok) {
      thaiStatusNotice = turningOffPanel
          ? 'ดับหน้าจอทีวีแล้ว (เสียงยังเล่นต่อ กดซ้ำเพื่อเปิดจอ)'
          : 'เปิดหน้าจอทีวีกลับคืนแล้ว';
    } else {
      audioOnlyEnabled = !turningOffPanel;
      errorMessage = 'สั่งดับ/เปิดหน้าจอไม่สำเร็จ กรุณาเชื่อมต่อ ADB (พอร์ต 5555) ก่อน';
    }
    notifyListeners();
    return ok;
  }

  Future<bool> applySoundPreset(SoundPresetV20 preset, {bool silent = false}) async {
    final tv = activeTv;
    if (tv == null) return false;
    soundPreset = preset;
    if (!silent) nightModeEnabled = false;
    notifyListeners();
    final ok = await _transport.adbSetSoundPreset(tv.ip, preset.name);
    if (_disposed) return ok;
    if (!silent) {
      if (ok) {
        final label = switch (preset) {
          SoundPresetV20.standard => 'มาตรฐาน',
          SoundPresetV20.cinema => 'ดูหนัง (DTS Virtual:X + Dolby)',
          SoundPresetV20.voice => 'พูดชัด / YouTube',
          SoundPresetV20.music => 'ฟังเพลง',
        };
        thaiStatusNotice = 'จูนเสียงโหมด $label เรียบร้อย';
      } else {
        errorMessage = 'จูนเสียงไม่สำเร็จ กรุณาเชื่อมต่อ ADB (พอร์ต 5555) ก่อน';
      }
      notifyListeners();
    }
    return ok;
  }

  Future<void> setAutoSoundTuneEnabled(bool enabled) async {
    autoSoundTuneEnabled = enabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefAutoSoundTune, enabled);
    if (enabled && currentAppPackage != null) {
      _maybeAutoTuneSoundForPackage(currentAppPackage!);
    }
  }

  void _maybeAutoTuneSoundForPackage(String pkg) {
    if (!autoSoundTuneEnabled || nightModeEnabled || pkg == _lastAutoTunedPackage) return;
    SoundPresetV20? target;
    if (pkg == 'com.netflix.ninja' ||
        pkg == 'com.seemoviethai.tv' ||
        pkg == 'com.hush.yamby' ||
        pkg.startsWith('in.startv.hotstar') ||
        pkg == 'com.disney.disneyplus' ||
        pkg.startsWith('com.iqiyi.') ||
        pkg == 'com.tencent.qqlivei18n' ||
        pkg.startsWith('com.monomax') ||
        pkg == 'com.doonung.dtv' ||
        pkg.startsWith('com.ais.mimo.aisplay') ||
        pkg == 'net.oned.application' ||
        pkg == 'com.gmm.onehd' ||
        pkg == 'com.viu.tv') {
      target = SoundPresetV20.cinema;
    } else if (pkg == 'org.smarttube.stable' || pkg == 'com.google.android.youtube.tv') {
      target = SoundPresetV20.voice;
    } else if (pkg == 'com.google.android.youtube.tvmusic') {
      target = SoundPresetV20.music;
    }
    if (target != null) {
      _lastAutoTunedPackage = pkg;
      unawaited(applySoundPreset(target, silent: true));
    }
  }

  Future<bool> boostTv() async {
    final tv = activeTv;
    if (tv == null) {
      errorMessage = 'กรุณาเชื่อมต่อทีวีก่อนเร่งความเร็ว';
      notifyListeners();
      return false;
    }
    if (isBoostingTv) return false;
    isBoostingTv = true;
    errorMessage = null;
    thaiStatusNotice = 'กำลังล้างแคชและคืน RAM บนทีวี...';
    notifyListeners();
    try {
      final res = await _transport.adbBoostTv(tv.ip);
      if (_disposed) return res != null;
      if (res != null) {
        final freedMb = (res['freedStorageMb'] as num?)?.toInt() ?? 0;
        tvFreeStorageMb = (res['freeStorageMb'] as num?)?.toInt() ?? tvFreeStorageMb;
        tvFreeRamMb = (res['freeRamMb'] as num?)?.toInt() ?? tvFreeRamMb;
        final ramText = tvFreeRamMb != null ? ' • RAM ว่าง $tvFreeRamMb MB' : '';
        thaiStatusNotice = freedMb > 0
            ? 'เร่งความเร็วทีวีแล้ว (คืนพื้นที่ $freedMb MB$ramText)'
            : 'ล้างแคชและคืน RAM เรียบร้อย$ramText';
        return true;
      }
      errorMessage = 'เร่งความเร็วไม่สำเร็จ กรุณาเชื่อมต่อ ADB (พอร์ต 5555) ก่อน';
      thaiStatusNotice = null;
      return false;
    } finally {
      isBoostingTv = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> setThemePreset(AppThemePresetV23 preset) async {
    if (themePreset == preset) return;
    themePreset = preset;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefThemePreset, preset.name);
  }

  Future<bool> pickAndInstallApkToTv() async {
    final tv = activeTv;
    if (tv == null) {
      errorMessage = 'กรุณาเชื่อมต่อทีวีก่อนติดตั้งไฟล์ APK';
      notifyListeners();
      return false;
    }
    if (isInstallingApk) return false;
    final picked = await _transport.pickApkFile();
    if (_disposed || picked == null) return false;
    final localPath = picked['path'] as String?;
    final fileName = (picked['name'] as String?) ?? 'app.apk';
    if (localPath == null || localPath.isEmpty) return false;

    isInstallingApk = true;
    errorMessage = null;
    thaiStatusNotice = 'กำลังส่งและติดตั้ง $fileName ลงทีวี...';
    notifyListeners();
    try {
      final res = await _transport.adbInstallApk(tv.ip, localPath);
      if (_disposed) return res?['ok'] == true;
      final ok = res?['ok'] == true;
      if (ok) {
        thaiStatusNotice = 'ติดตั้ง $fileName ลงทีวีเรียบร้อยแล้ว';
      } else {
        final msg = (res?['message'] as String?) ?? 'ติดตั้ง APK ไม่สำเร็จ';
        errorMessage = 'ติดตั้ง $fileName ไม่สำเร็จ: $msg';
        thaiStatusNotice = null;
      }
      return ok;
    } finally {
      isInstallingApk = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<List<String>> loadTvInstalledApps() async {
    final tv = activeTv;
    if (tv == null) return const [];
    if (isLoadingTvApps) return tvInstalledPackages;
    isLoadingTvApps = true;
    notifyListeners();
    try {
      final pkgs = await _transport.adbListInstalledApps(tv.ip);
      if (_disposed) return pkgs;
      tvInstalledPackages = pkgs;
      return pkgs;
    } finally {
      isLoadingTvApps = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<String?> pickCustomCardImage() => _transport.pickImageFile();

  Future<void> assignTvAppToSlot({
    required int slotIndex,
    required String packageName,
    String? customLabel,
    String? customIconPath,
  }) async {
    if (slotIndex < 0 || slotIndex >= shortcuts.length) return;
    final pkg = packageName.trim();
    if (pkg.isEmpty) return;

    // If package matches a built-in preset and user didn't pick a custom image, reuse crisp preset.
    final builtIn = AppShortcutV2.presets.where((p) =>
        p.packageName == pkg || AppShortcutV2.candidatePackagesFor(p).contains(pkg));
    if (builtIn.isNotEmpty && (customIconPath == null || customIconPath.isEmpty)) {
      final preset = builtIn.first;
      await updateShortcut(
        slotIndex,
        AppShortcutV2(
          id: preset.id,
          label: (customLabel != null && customLabel.trim().isNotEmpty)
              ? customLabel.trim()
              : preset.label,
          packageName: pkg,
          launchStrategy: preset.launchStrategy,
          appLink: preset.appLink,
          homeSlotIndex: preset.homeSlotIndex,
          assetPath: preset.assetPath,
          brandColorHex: preset.brandColorHex,
        ),
      );
      thaiStatusNotice = 'อัปเดตการ์ดช่อง ${slotIndex + 1} เป็น ${preset.label} แล้ว';
      notifyListeners();
      return;
    }

    String? iconPath = customIconPath;
    int brandColorHex = _paletteColorForPackage(pkg);
    final tv = activeTv;
    if ((iconPath == null || iconPath.isEmpty) && tv != null) {
      final fetched = await _transport.adbFetchAppIcon(tv.ip, pkg);
      if (fetched != null) {
        iconPath = fetched['path'] as String?;
        final hex = (fetched['brandColorHex'] as num?)?.toInt();
        if (hex != null) brandColorHex = hex;
      }
    }

    final label = (customLabel != null && customLabel.trim().isNotEmpty)
        ? customLabel.trim()
        : AppShortcutV2.friendlyAppName(pkg);

    await updateShortcut(
      slotIndex,
      AppShortcutV2(
        id: 'custom_$pkg',
        label: label,
        packageName: pkg,
        launchStrategy: AppLaunchStrategy.appLink,
        localIconPath: iconPath,
        brandColorHex: brandColorHex,
      ),
    );
    thaiStatusNotice = 'เพิ่มการ์ด "$label" ในช่อง ${slotIndex + 1} แล้ว';
    notifyListeners();
  }

  static int _paletteColorForPackage(String pkg) {
    const colors = [
      0xFF0A84FF,
      0xFF5E5CE6,
      0xFF30D158,
      0xFFFF9F0A,
      0xFFBF5AF2,
      0xFF64D2FF,
      0xFFFF375F,
    ];
    return colors[pkg.hashCode.abs() % colors.length];
  }

  Future<void> openTvSettings({
    Duration stepDelay = const Duration(milliseconds: 250),
  }) async {
    if (controlMode == ControlModeV13.ir) {
      await sendIr(IrAction.menu);
      return;
    }
    final tv = activeTv;
    if (tv != null && await _transport.adbOpenSettings(tv.ip)) {
      return;
    }
    await sendKey(RemoteKeyCodeV4.home);
    if (stepDelay > Duration.zero) {
      await Future<void>.delayed(const Duration(milliseconds: 550));
    }
    await sendKey(RemoteKeyCodeV4.dpadUp);
    if (stepDelay > Duration.zero) await Future<void>.delayed(stepDelay);
    await sendKey(RemoteKeyCodeV4.dpadRight);
    if (stepDelay > Duration.zero) await Future<void>.delayed(stepDelay);
    await sendKey(RemoteKeyCodeV4.dpadRight);
    if (stepDelay > Duration.zero) await Future<void>.delayed(stepDelay);
    await sendKey(RemoteKeyCodeV4.dpadCenter);
  }

  Future<void> sendText(String text) async {
    if (text.isEmpty) return;
    if (controlMode == ControlModeV13.ir) {
      errorMessage = 'การพิมพ์ข้อความรองรับเฉพาะโหมด Wi-Fi';
      notifyListeners();
      return;
    }
    if (status != ConnectionStatusV13.connected) {
      if (activeTv != null && pairedIps.contains(activeTv!.ip)) {
        final ok = await connectRemote(activeTv!);
        if (!ok) return;
      } else {
        errorMessage = 'กรุณาเชื่อมต่อทีวีผ่าน Wi-Fi ก่อนส่งข้อความ';
        notifyListeners();
        return;
      }
    }
    try {
      final bytes = frameMessage(
        RemoteCodecV4.encodeImeBatchEdit(
          text: text,
          imeCounter: _imeCounter,
          fieldCounter: _imeFieldCounter,
        ),
      );
      await _transport.sendBytes(_remoteChannel, bytes);
    } catch (_) {
      _cancelWatchdog();
      status = ConnectionStatusV13.offline;
      isTvOn = false;
      _onTvUnavailable('การเชื่อมต่อทีวีหลุดขณะส่งข้อความ');
      _scheduleReconnectIfPaired();
      notifyListeners();
    }
  }

  Future<void> sendBackspace() => sendKey(RemoteKeyCodeV4.del);

  Future<void> sendEnter() => sendKey(RemoteKeyCodeV4.enter);

  Future<bool> handleSharedText(String rawText) async {
    final normalized = YoutubeLinkParserV14.extractNormalizedUrl(rawText);
    if (normalized == null) {
      errorMessage = 'ไม่พบลิงก์ YouTube ที่รองรับในข้อความหรือคลิปบอร์ด';
      notifyListeners();
      return false;
    }
    return openYoutubeUrl(normalized);
  }

  Future<bool> openYoutubeUrl(String url) async {
    errorMessage = null;
    if (status == ConnectionStatusV13.connected && controlMode == ControlModeV13.wifi) {
      await _transport.sendBytes(
        _remoteChannel,
        frameMessage(RemoteCodecV4.encodeAppLinkLaunch(url)),
      );
      thaiStatusNotice = 'กำลังเปิดคลิป YouTube บนทีวี...';
      notifyListeners();
      return true;
    }
    _pendingSharedYoutubeUrl = url;
    thaiStatusNotice = 'กำลังเชื่อมต่อทีวีเพื่อเปิดคลิป YouTube...';
    notifyListeners();
    final tv = activeTv;
    if (tv != null && pairedIps.contains(tv.ip) && status == ConnectionStatusV13.offline) {
      unawaited(connectRemote(tv, isAutoReconnect: true));
    }
    return true;
  }

  void _flushPendingSharedYoutube() {
    final pending = _pendingSharedYoutubeUrl;
    if (pending == null || controlMode != ControlModeV13.wifi) return;
    _pendingSharedYoutubeUrl = null;
    unawaited(
      _transport.sendBytes(
        _remoteChannel,
        frameMessage(RemoteCodecV4.encodeAppLinkLaunch(pending)),
      ),
    );
    thaiStatusNotice = 'กำลังเปิดคลิป YouTube บนทีวี...';
  }

  void onAppResumed() {
    if (_disposed || _manualDisconnect) return;
    unawaited(
      _transport.getNativeSleepTimerRemaining().then((rem) {
        if (_disposed) return;
        final next = rem > 0 ? Duration(seconds: rem) : null;
        if (next != sleepTimerRemaining) {
          sleepTimerRemaining = next;
          notifyListeners();
        }
      }),
    );
    final tv = activeTv;
    if (tv == null || !pairedIps.contains(tv.ip)) return;
    if (status == ConnectionStatusV13.offline) {
      _cancelReconnect();
      unawaited(connectRemote(tv, isAutoReconnect: true));
    }
  }

  Future<void> toggleVoiceSearch() async {
    if (isVoiceListening) return;
    if (controlMode == ControlModeV13.ir) {
      errorMessage = 'สั่งงานด้วยเสียงรองรับเฉพาะโหมด Wi-Fi';
      notifyListeners();
      return;
    }
    if (status != ConnectionStatusV13.connected) {
      errorMessage = 'กรุณาเชื่อมต่อทีวีผ่าน Wi-Fi ก่อนสั่งงานด้วยเสียง';
      notifyListeners();
      return;
    }

    isVoiceListening = true;
    errorMessage = null;
    notifyListeners();

    try {
      final spoken = await _transport.recognizeSpeech();
      if (_disposed) return;
      if (spoken != null && spoken.trim().isNotEmpty) {
        await handleRecognizedSpeech(spoken.trim());
      }
    } catch (_) {
      if (!_disposed) {
        errorMessage = 'ไม่สามารถเปิดไมค์รับรู้เสียงพูดของ Google ได้';
      }
    } finally {
      isVoiceListening = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> handleRecognizedSpeech(String spoken) async {
    final q = spoken.trim();
    if (q.isEmpty) return;
    final lower = q.toLowerCase();

    // Direct Thai/English voice control commands
    if (lower.contains('เพิ่มเสียง') || lower.contains('ดังขึ้น') || lower.contains('volume up')) {
      await sendKey(RemoteKeyCodeV4.volumeUp);
      await sendKey(RemoteKeyCodeV4.volumeUp);
      thaiStatusNotice = 'สั่งด้วยเสียง: เพิ่มเสียง';
      notifyListeners();
      return;
    }
    if (lower.contains('ลดเสียง') || lower.contains('เบาเสียง') || lower.contains('volume down')) {
      await sendKey(RemoteKeyCodeV4.volumeDown);
      await sendKey(RemoteKeyCodeV4.volumeDown);
      thaiStatusNotice = 'สั่งด้วยเสียง: ลดเสียง';
      notifyListeners();
      return;
    }
    if (lower.contains('ปิดเสียง') || lower.contains('mute')) {
      await sendKey(RemoteKeyCodeV4.volumeMute);
      thaiStatusNotice = 'สั่งด้วยเสียง: ปิด/เปิดเสียง';
      notifyListeners();
      return;
    }
    if (lower.contains('ปิดทีวี') || lower.contains('turn off')) {
      await sendKey(RemoteKeyCodeV4.power, irFallback: IrAction.power);
      thaiStatusNotice = 'สั่งด้วยเสียง: ปิดทีวี';
      notifyListeners();
      return;
    }
    if (lower == 'หน้าหลัก' || lower == 'โฮม' || lower == 'home') {
      await sendKey(RemoteKeyCodeV4.home);
      thaiStatusNotice = 'สั่งด้วยเสียง: หน้าหลัก';
      notifyListeners();
      return;
    }
    if (lower == 'ย้อนกลับ' || lower == 'กลับ' || lower == 'back') {
      await sendKey(RemoteKeyCodeV4.back);
      thaiStatusNotice = 'สั่งด้วยเสียง: ย้อนกลับ';
      notifyListeners();
      return;
    }
    if (lower == 'หยุด' || lower == 'เล่น' || lower == 'pause' || lower == 'play') {
      await sendKey(RemoteKeyCodeV4.mediaPlayPause);
      thaiStatusNotice = 'สั่งด้วยเสียง: เล่น/หยุด';
      notifyListeners();
      return;
    }

    // Smart Thai Voice Control for v23 TV system features
    // Check "เปิดจอ" BEFORE "ปิดจอ" because Thai "เปิดจอ" contains the code points "ปิดจอ".
    if (lower.contains('เปิดจอ') || lower.contains('คืนจอ')) {
      if (audioOnlyEnabled) {
        await toggleAudioOnly();
      }
      return;
    }
    if (lower.contains('ดับจอ') || lower.contains('พักจอ') || lower.contains('ปิดจอ')) {
      if (!audioOnlyEnabled) {
        await toggleAudioOnly();
      }
      return;
    }
    if (lower.contains('ปิดโหมดกลางคืน') || lower.contains('ออกโหมดกลางคืน')) {
      if (nightModeEnabled) {
        await toggleNightMode();
      }
      return;
    }
    if (lower.contains('โหมดกลางคืน') || lower == 'กลางคืน') {
      if (!nightModeEnabled) {
        await toggleNightMode();
      }
      return;
    }
    if (lower.contains('เสียงดูหนัง') || lower.contains('โหมดดูหนัง')) {
      await applySoundPreset(SoundPresetV20.cinema);
      return;
    }
    if (lower.contains('เสียงพูดชัด') || lower.contains('พูดชัด')) {
      await applySoundPreset(SoundPresetV20.voice);
      return;
    }
    if (lower.contains('เสียงเพลง') || lower.contains('โหมดเพลง')) {
      await applySoundPreset(SoundPresetV20.music);
      return;
    }
    if (lower.contains('เสียงมาตรฐาน') || lower.contains('เสียงปกติ')) {
      await applySoundPreset(SoundPresetV20.standard);
      return;
    }
    if (lower.contains('ล้างแคช') || lower.contains('เคลียร์แคช') || lower.contains('เร่งความเร็ว')) {
      await boostTv();
      return;
    }
    if (lower.contains('ยกเลิกตั้งเวลา') || lower.contains('ยกเลิกปิดทีวี')) {
      cancelSleepTimer();
      return;
    }

    // Dynamic Sleep Timer voice parser (e.g. "ตั้งปิด 45 นาที", "ตั้งปิด 1 ชั่วโมง 20 นาที", "ตั้งปิดครึ่งชั่วโมง")
    if (lower.contains('ตั้งปิด') || lower.contains('ตั้งเวลาปิด') || lower.contains('ปิดทีวีใน')) {
      final mins = parseThaiSleepTimerMinutes(lower);
      if (mins != null && mins > 0) {
        startSleepTimer(Duration(minutes: mins));
        return;
      }
    }

    // Dynamic TV Backlight voice parser (e.g. "แสง 25", "ความสว่าง 80%", "เพิ่มแสง", "ลดแสง")
    if (lower.contains('แสง') || lower.contains('ความสว่าง')) {
      final numMatch = RegExp(r'(\d{1,3})').firstMatch(lower);
      if (numMatch != null) {
        final target = int.tryParse(numMatch.group(1)!)?.clamp(0, 100);
        if (target != null) {
          await setTvBacklight(target);
          thaiStatusNotice = 'สั่งด้วยเสียง: ปรับแสงหน้าจอเป็น $target%';
          notifyListeners();
          return;
        }
      } else if (lower.contains('เพิ่ม') || lower.contains('สว่างขึ้น')) {
        final next = ((tvBacklight ?? 80) + 15).clamp(0, 100);
        await setTvBacklight(next);
        thaiStatusNotice = 'สั่งด้วยเสียง: เพิ่มแสงหน้าจอเป็น $next%';
        notifyListeners();
        return;
      } else if (lower.contains('ลด') || lower.contains('มืดลง')) {
        final next = ((tvBacklight ?? 80) - 15).clamp(0, 100);
        await setTvBacklight(next);
        thaiStatusNotice = 'สั่งด้วยเสียง: ลดแสงหน้าจอเป็น $next%';
        notifyListeners();
        return;
      }
    }

    // Launch app by voice ("เปิดยูทูป", "เปิดซีมูฟวี่", etc.)
    if (lower.startsWith('เปิด') || lower.startsWith('open ')) {
      final appMatchers = <String, List<String>>{
        'youtube': ['ยูทูป', 'ยูทูบ', 'youtube'],
        'smarttube': ['สมาร์ททูป', 'smarttube', 'smart tube'],
        'seemoviethai': ['ซีมูฟวี่', 'seemovie', 'see movie'],
        'yamby': ['แยมบี้', 'แย้มบี้', 'yamby'],
        'playstore': ['เพลย์สโตร์', 'play store', 'playstore'],
        'netflix': ['เน็ตฟลิกซ์', 'เนตฟลิก', 'netflix'],
        'disney_hotstar': ['ดิสนีย์', 'disney'],
        'ais_play': ['เอไอเอส', 'ais play'],
        'monomax': ['โมโนแมกซ์', 'monomax'],
        'oned': ['วันดี', 'oned', 'one d'],
        'iqiyi': ['อ้ายฉีอี้', 'iqiyi'],
        'wetv': ['วีทีวี', 'wetv', 'we tv'],
        'viu': ['วิว', 'viu'],
      };
      for (final entry in appMatchers.entries) {
        if (entry.value.any((kw) => lower.contains(kw))) {
          final target = AppShortcutV2.presets.firstWhere(
            (p) => p.id == entry.key,
            orElse: () => shortcuts.first,
          );
          await launchApp(target);
          thaiStatusNotice = 'สั่งด้วยเสียง: เปิด ${target.label}';
          notifyListeners();
          return;
        }
      }
    }

    // Default: inject recognized Thai/English search text into TV + press Enter
    await sendText(q);
    await sendEnter();
    thaiStatusNotice = 'ส่งคำค้นเสียง: "$q"';
    notifyListeners();
  }

  static int? parseThaiSleepTimerMinutes(String lower) {
    var total = 0;
    if (lower.contains('ครึ่งชั่วโมง') || lower.contains('ครึ่งชม')) {
      total += 30;
    }
    final hrMatch = RegExp(r'(\d+)\s*(?:ชั่วโมง|ชม\.?|hour|hr)').firstMatch(lower);
    if (hrMatch != null) {
      total += (int.tryParse(hrMatch.group(1)!) ?? 0) * 60;
    }
    final minMatch = RegExp(r'(\d+)\s*(?:นาที|min)').firstMatch(lower);
    if (minMatch != null) {
      total += int.tryParse(minMatch.group(1)!) ?? 0;
    }
    if (total == 0) {
      final bareNum = RegExp(r'(\d+)').firstMatch(lower);
      if (bareNum != null) {
        total = int.tryParse(bareNum.group(1)!) ?? 0;
      }
    }
    return total > 0 ? total : null;
  }

  Future<void> launchApp(
    AppShortcutV2 shortcut, {
    Duration stepDelay = const Duration(milliseconds: 220),
  }) async {
    if (controlMode == ControlModeV13.ir) {
      errorMessage = 'เปิดแอปทางลัดรองรับเฉพาะโหมด Wi-Fi';
      notifyListeners();
      return;
    }
    if (status != ConnectionStatusV13.connected) {
      if (activeTv != null && pairedIps.contains(activeTv!.ip)) {
        final ok = await connectRemote(activeTv!);
        if (!ok) return;
      } else {
        errorMessage = 'ยังไม่ได้จับคู่ทีวี กรุณากด "เริ่มจับคู่" ก่อนเปิดแอป';
        notifyListeners();
        return;
      }
    }

    // 1) Prefer direct ADB over Wi-Fi package launch (works regardless of TV Home row order).
    final tv = activeTv;
    if (tv != null) {
      final candidates = AppShortcutV2.candidatePackagesFor(shortcut);
      if (candidates.isNotEmpty && await _transport.adbLaunchApp(tv.ip, candidates)) {
        return;
      }
    }

    // 2) Fallback: safe https:// AppLink or Home row macro (never sends market://).
    if (shortcut.launchStrategy == AppLaunchStrategy.appLink &&
        shortcut.appLink.isNotEmpty &&
        !shortcut.appLink.startsWith('market://')) {
      await _transport.sendBytes(
        _remoteChannel,
        frameMessage(RemoteCodecV4.encodeAppLinkLaunch(shortcut.appLink)),
      );
      return;
    }

    await sendKey(RemoteKeyCodeV4.home);
    if (stepDelay > Duration.zero) {
      await Future<void>.delayed(const Duration(milliseconds: 480));
    }
    for (var i = 0; i < shortcut.homeSlotIndex; i++) {
      await sendKey(RemoteKeyCodeV4.dpadRight);
      if (stepDelay > Duration.zero) {
        await Future<void>.delayed(stepDelay);
      }
    }
    await sendKey(RemoteKeyCodeV4.dpadCenter);
  }

  Future<void> updateShortcut(int index, AppShortcutV2 shortcut) async {
    if (index < 0 || index >= shortcuts.length) return;
    final updated = List<AppShortcutV2>.from(shortcuts);
    updated[index] = shortcut;
    shortcuts = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefShortcuts, AppShortcutV2.encodeList(shortcuts));
    notifyListeners();
  }

  Future<void> swapShortcuts(int fromIndex, int toIndex) async {
    if (fromIndex == toIndex) return;
    if (fromIndex < 0 || fromIndex >= shortcuts.length) return;
    if (toIndex < 0 || toIndex >= shortcuts.length) return;
    final updated = List<AppShortcutV2>.from(shortcuts);
    final temp = updated[fromIndex];
    updated[fromIndex] = updated[toIndex];
    updated[toIndex] = temp;
    shortcuts = updated;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefShortcuts, AppShortcutV2.encodeList(shortcuts));
  }

  void clearError() {
    errorMessage = null;
    notifyListeners();
  }

  void _onTvUnavailable(String reason) {
    _wasTvOffOrOffline = true;
    if (hasIr) {
      controlMode = ControlModeV13.ir;
      thaiStatusNotice = '$reason ระบบสลับไปใช้โหมด IR อัตโนมัติ';
      errorMessage = null;
    } else {
      thaiStatusNotice = '$reason กำลังรอเชื่อมต่อใหม่...';
    }
  }

  void _applyTvStateTransition() {
    if (status == ConnectionStatusV13.connected && !isTvOn) {
      _wasTvOffOrOffline = true;
      if (hasIr) {
        controlMode = ControlModeV13.ir;
        thaiStatusNotice = 'ทีวีปิดอยู่ ระบบสลับไปใช้โหมด IR อัตโนมัติ';
      }
      return;
    }
    if (status == ConnectionStatusV13.connected && isTvOn && _wasTvOffOrOffline) {
      _wasTvOffOrOffline = false;
      if (controlMode != ControlModeV13.wifi) {
        controlMode = ControlModeV13.wifi;
        thaiStatusNotice = 'ทีวีกลับมาออนไลน์แล้ว สลับกลับโหมด Wi-Fi อัตโนมัติ';
      } else {
        thaiStatusNotice = null;
      }
      errorMessage = null;
    } else if (status == ConnectionStatusV13.connected && isTvOn) {
      thaiStatusNotice = null;
      errorMessage = null;
    }
  }

  void _cancelWatchdog() {
    _watchdogTimer?.cancel();
    _watchdogTimer = null;
  }

  void _resetWatchdog() {
    _cancelWatchdog();
    if (_disposed || status != ConnectionStatusV13.connected) return;
    _watchdogTimer = Timer(watchdogTimeout, () {
      if (_disposed || status != ConnectionStatusV13.connected) return;
      unawaited(_transport.closeSocket(_remoteChannel));
      status = ConnectionStatusV13.offline;
      isTvOn = false;
      _onTvUnavailable('ไม่ได้รับสัญญาณตอบกลับจากทีวี');
      _scheduleReconnectIfPaired();
      notifyListeners();
    });
  }

  void _cancelReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }

  void _scheduleReconnectIfPaired() {
    if (_disposed || _manualDisconnect) return;
    final tv = activeTv;
    if (tv == null || !pairedIps.contains(tv.ip)) return;
    _reconnectAttempt++;
    final multiplier = _reconnectAttempt > 4 ? 4 : _reconnectAttempt;
    final delay = reconnectBaseDelay * multiplier;
    _cancelReconnect();
    _reconnectTimer = Timer(delay, () {
      if (_disposed || _manualDisconnect) return;
      unawaited(connectRemote(tv, isAutoReconnect: true));
    });
  }

  void _onSocketEvent(TvSocketEventV13 event) {
    if (event.channelId == _pairingChannel) {
      if (event.type == 'data' && event.bytes != null) {
        for (final frame in _pairingSplitter.addBytes(event.bytes!)) {
          _handlePairingFrame(frame);
        }
      } else if (event.type == 'closed' || event.type == 'error') {
        if (_pairingPromptCompleter != null && !_pairingPromptCompleter!.isCompleted) {
          _pairingPromptCompleter!.completeError('การเชื่อมต่อจับคู่ถูกตัด');
        }
        if (_pairingDoneCompleter != null && !_pairingDoneCompleter!.isCompleted) {
          _pairingDoneCompleter!.completeError('การเชื่อมต่อจับคู่ถูกตัด');
        }
      }
      return;
    }

    if (event.channelId == _remoteChannel) {
      if (event.type == 'data' && event.bytes != null) {
        _resetWatchdog();
        for (final frame in _remoteSplitter.addBytes(event.bytes!)) {
          _handleRemoteFrame(frame);
        }
      } else if (event.type == 'closed' || event.type == 'error') {
        _cancelWatchdog();
        if (_remoteReadyCompleter != null && !_remoteReadyCompleter!.isCompleted) {
          _remoteReadyCompleter!.completeError('การเชื่อมต่อถูกตัด');
        }
        if (status == ConnectionStatusV13.connected) {
          status = ConnectionStatusV13.offline;
          isTvOn = false;
          _onTvUnavailable('การเชื่อมต่อทีวีหลุด');
          _scheduleReconnectIfPaired();
          notifyListeners();
        }
      }
    }
  }

  void _handlePairingFrame(Uint8List frame) {
    final msg = PoloCodec.decodeOuterMessage(frame);
    if (!msg.isOk) {
      final err = Exception('ทีวีปฏิเสธการจับคู่ (รหัสสถานะ ${msg.status})');
      if (_pairingPromptCompleter != null && !_pairingPromptCompleter!.isCompleted) {
        _pairingPromptCompleter!.completeError(err);
      }
      if (_pairingDoneCompleter != null && !_pairingDoneCompleter!.isCompleted) {
        _pairingDoneCompleter!.completeError(err);
      }
      return;
    }
    switch (msg.kind) {
      case PoloMessageKind.pairingRequestAck:
        unawaited(_transport.sendBytes(_pairingChannel, frameMessage(PoloCodec.encodeOptions())));
      case PoloMessageKind.options:
        unawaited(_transport.sendBytes(_pairingChannel, frameMessage(PoloCodec.encodeConfiguration())));
      case PoloMessageKind.configurationAck:
        if (_pairingPromptCompleter != null && !_pairingPromptCompleter!.isCompleted) {
          _pairingPromptCompleter!.complete();
        }
      case PoloMessageKind.secretAck:
        if (_pairingDoneCompleter != null && !_pairingDoneCompleter!.isCompleted) {
          _pairingDoneCompleter!.complete();
        }
      case PoloMessageKind.unknown:
        break;
    }
  }

  void _handleRemoteFrame(Uint8List frame) {
    final msg = RemoteCodecV4.decodeMessage(frame);
    switch (msg.kind) {
      case RemoteMessageKindV4.configure:
        final supported = msg.supportedFeatures ?? RemoteFeatureV4.defaultClientMask;
        _activeFeatures = RemoteFeatureV4.defaultClientMask & supported;
        unawaited(
          _transport.sendBytes(
            _remoteChannel,
            frameMessage(RemoteCodecV4.encodeConfigure(features: _activeFeatures)),
          ),
        );
      case RemoteMessageKindV4.setActive:
        unawaited(
          _transport.sendBytes(
            _remoteChannel,
            frameMessage(RemoteCodecV4.encodeSetActive(_activeFeatures)),
          ),
        );
      case RemoteMessageKindV4.start:
        isTvOn = msg.isOn ?? true;
        if (_remoteReadyCompleter != null && !_remoteReadyCompleter!.isCompleted) {
          _remoteReadyCompleter!.complete();
        }
        status = ConnectionStatusV13.connected;
        _resetWatchdog();
        _applyTvStateTransition();
        _flushPendingSharedYoutube();
        notifyListeners();
      case RemoteMessageKindV4.pingRequest:
        if (!_transport.nativeHandlesPing) {
          unawaited(
            _transport.sendBytes(
              _remoteChannel,
              frameMessage(RemoteCodecV4.encodePingResponse(msg.pingVal1 ?? 0)),
            ),
          );
        }
      case RemoteMessageKindV4.setVolumeLevel:
        volumeLevel = msg.volumeLevel;
        volumeMax = msg.volumeMax;
        volumeMuted = msg.volumeMuted ?? false;
        notifyListeners();
      case RemoteMessageKindV4.imeKeyInject:
        if (msg.currentAppPackage != null && msg.currentAppPackage!.isNotEmpty) {
          currentAppPackage = msg.currentAppPackage;
          _maybeAutoTuneSoundForPackage(msg.currentAppPackage!);
        }
        // In proto3, omitted varint fields decode as null and mean 0.
        _imeCounter = msg.imeCounter ?? 0;
        _imeFieldCounter = msg.imeFieldCounter ?? 0;
        _hasImeCounter = _imeCounter != 0;
        _hasImeFieldCounter = _imeFieldCounter != 0;
        notifyListeners();
      case RemoteMessageKindV4.imeShowRequest:
        _imeFieldCounter = msg.imeFieldCounter ?? 0;
        _hasImeFieldCounter = true;
      case RemoteMessageKindV4.imeBatchEdit:
        if (!_hasImeCounter && msg.imeCounter != null) {
          _imeCounter = msg.imeCounter!;
        }
        if (!_hasImeFieldCounter && msg.imeFieldCounter != null) {
          _imeFieldCounter = msg.imeFieldCounter!;
        }
      case RemoteMessageKindV4.error:
        errorMessage = 'ทีวีแจ้งข้อผิดพลาดในการรับคำสั่ง';
        notifyListeners();
      case RemoteMessageKindV4.voiceBegin:
      case RemoteMessageKindV4.voiceEnd:
      case RemoteMessageKindV4.unknown:
        break;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _manualDisconnect = true;
    _cancelReconnect();
    _cancelWatchdog();
    _sleepTimer?.cancel();
    _updateProgressSub?.cancel();
    _hwKeySub?.cancel();
    _shareSub?.cancel();
    _sleepTimerEventSub?.cancel();
    _socketSub?.cancel();
    unawaited(_transport.closeSocket(_pairingChannel));
    unawaited(_transport.closeSocket(_remoteChannel));
    super.dispose();
  }
}
