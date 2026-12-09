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
import '../services/update_checker_v10.dart';
import '../services/wol_sender_v10.dart';

enum ControlModeV10 { wifi, ir }

enum ConnectionStatusV10 { offline, scanning, pairing, connecting, connected }

class TlsCertParamsV10 {
  const TlsCertParamsV10({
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

class TvSocketEventV10 {
  const TvSocketEventV10({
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

abstract interface class TvTransportV10 {
  Stream<TvSocketEventV10> get socketEvents;
  Stream<double> get updateDownloadProgressStream;
  Stream<String> get hardwareKeyEvents;
  Future<void> setInterceptVolumeKeys(bool enabled);
  Future<bool> sendWakeOnLan(String mac, {String? tvIp});
  Future<String> downloadAndInstallApk(String url);
  Future<String?> recognizeSpeech({String prompt = 'พูดคำสั่งหรือคำค้นหาสำหรับทีวี...'});
  Future<List<TvDevice>> scanWifiTvs();
  Future<bool> hasIrEmitter();
  Future<void> transmitIr(IrPattern pattern);
  Future<void> openUrl(String url);
  Future<void> connectSocket(String channelId, String host, int port);
  Future<void> sendBytes(String channelId, Uint8List bytes);
  Future<void> closeSocket(String channelId);
  Future<TlsCertParamsV10> getCertParams(String channelId);
}

class MethodChannelTvTransportV10 implements TvTransportV10 {
  static const _tlsMethod = MethodChannel('tv_remote/tls');
  static const _tlsEvents = EventChannel('tv_remote/tls_events');
  static const _discovery = MethodChannel('tv_remote/discovery');
  static const _ir = MethodChannel('tv_remote/ir');
  static const _system = MethodChannel('tv_remote/system');
  static const _voiceMethod = MethodChannel('tv_remote/voice');
  static const _updaterMethod = MethodChannel('tv_remote/updater');
  static const _updaterEvents = EventChannel('tv_remote/updater_progress');
  static const _hwKeyEvents = EventChannel('tv_remote/hw_keys');

  Stream<TvSocketEventV10>? _cachedEvents;
  Stream<double>? _cachedUpdateProgress;
  Stream<String>? _cachedHwKeys;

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
  Future<void> setInterceptVolumeKeys(bool enabled) async {
    try {
      await _system.invokeMethod<bool>('setInterceptVolumeKeys', {'enabled': enabled});
    } catch (_) {}
  }

  @override
  Future<bool> sendWakeOnLan(String mac, {String? tvIp}) => WolSenderV10.send(mac, tvIp: tvIp);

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
  Stream<TvSocketEventV10> get socketEvents {
    _cachedEvents ??= _tlsEvents.receiveBroadcastStream().map((event) {
      final map = Map<Object?, Object?>.from(event as Map);
      return TvSocketEventV10(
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
  Future<TlsCertParamsV10> getCertParams(String channelId) async {
    final res = Map<Object?, Object?>.from(
      (await _tlsMethod.invokeMethod<Map<Object?, Object?>>('getCertParams', {
        'channelId': channelId,
      }))!,
    );
    return TlsCertParamsV10(
      clientModulus: res['clientModulus'] as Uint8List,
      clientExponent: res['clientExponent'] as Uint8List,
      serverModulus: res['serverModulus'] as Uint8List,
      serverExponent: res['serverExponent'] as Uint8List,
    );
  }
}

class RemoteControllerV10 extends ChangeNotifier {
  RemoteControllerV10({
    TvTransportV10? transport,
    UpdateCheckerV10? updateChecker,
    this.reconnectBaseDelay = const Duration(seconds: 4),
    this.watchdogTimeout = const Duration(seconds: 30),
  })  : _transport = transport ?? MethodChannelTvTransportV10(),
        _updateChecker = updateChecker ?? UpdateCheckerV10();

  static const _prefSavedTv = 'saved_tv_device_v3';
  static const _prefPairedIps = 'paired_tv_ips_v3';
  static const _prefShortcuts = 'app_shortcuts_v3';
  static const _prefUseTouchpad = 'use_touchpad_v10';
  static const _prefHwVolEnabled = 'hw_vol_enabled_v10';
  static const _prefTvMac = 'tv_mac_wol_v10';
  static const String _pairingChannel = 'pairing';
  static const String _remoteChannel = 'remote';

  final TvTransportV10 _transport;
  final UpdateCheckerV10 _updateChecker;
  final Duration reconnectBaseDelay;
  final Duration watchdogTimeout;

  StreamSubscription<TvSocketEventV10>? _socketSub;
  StreamSubscription<double>? _updateProgressSub;
  StreamSubscription<String>? _hwKeySub;
  final FrameSplitter _pairingSplitter = FrameSplitter();
  final FrameSplitter _remoteSplitter = FrameSplitter();

  Completer<void>? _pairingPromptCompleter;
  Completer<void>? _pairingDoneCompleter;
  Completer<void>? _remoteReadyCompleter;
  Timer? _reconnectTimer;
  Timer? _watchdogTimer;
  int _reconnectAttempt = 0;
  bool _manualDisconnect = false;
  bool _manualModeOverride = false;
  bool _wasTvOffOrOffline = false;
  bool _disposed = false;
  bool isVoiceListening = false;

  List<TvDevice> discoveredTvs = const [];
  TvDevice? activeTv;
  Set<String> pairedIps = {};
  List<AppShortcutV2> shortcuts = AppShortcutV2.defaultFour();

  ControlModeV10 controlMode = ControlModeV10.wifi;
  ConnectionStatusV10 status = ConnectionStatusV10.offline;
  bool hasIr = false;
  bool isScanning = false;
  bool isTvOn = false;
  String? thaiStatusNotice;
  String? errorMessage;

  AppUpdateInfoV10? availableUpdate;
  bool isCheckingUpdate = false;
  bool isDownloadingUpdate = false;
  double updateDownloadProgress = 0.0;
  String? updateDownloadError;
  bool useTouchpad = false;
  bool hardwareVolumeEnabled = true;
  String savedMacAddress = '10:2D:41:73:29:E5';

  int? volumeLevel;
  int? volumeMax;
  bool volumeMuted = false;
  String? currentAppPackage;

  int _activeFeatures = RemoteFeatureV4.defaultClientMask;
  int _imeCounter = 0;
  int _imeFieldCounter = 0;

  String get connectionBadgeThai => switch (status) {
        ConnectionStatusV10.connected => isTvOn ? 'ออนไลน์' : 'ทีวีปิดอยู่',
        ConnectionStatusV10.connecting || ConnectionStatusV10.scanning => 'กำลังต่อ',
        ConnectionStatusV10.pairing => 'กำลังจับคู่',
        ConnectionStatusV10.offline => 'ออฟไลน์',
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
    hasIr = await _transport.hasIrEmitter();

    final prefs = await SharedPreferences.getInstance();
    shortcuts = AppShortcutV2.decodeList(prefs.getString(_prefShortcuts));
    pairedIps = (prefs.getStringList(_prefPairedIps) ?? const []).toSet();
    useTouchpad = prefs.getBool(_prefUseTouchpad) ?? false;
    hardwareVolumeEnabled = prefs.getBool(_prefHwVolEnabled) ?? true;
    savedMacAddress = prefs.getString(_prefTvMac) ?? '10:2D:41:73:29:E5';
    unawaited(_transport.setInterceptVolumeKeys(hardwareVolumeEnabled));

    final rawTv = prefs.getString(_prefSavedTv);
    if (rawTv != null) {
      try {
        activeTv = TvDevice.fromJson(jsonDecode(rawTv) as Map<String, dynamic>);
        discoveredTvs = [activeTv!];
      } catch (_) {}
    }
    notifyListeners();

    unawaited(checkForUpdates(silent: true));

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
        thaiStatusNotice = 'แอปเป็นเวอร์ชั่นล่าสุดแล้ว (${UpdateCheckerV10.currentVersionName})';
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
    if (status == ConnectionStatusV10.offline) {
      status = ConnectionStatusV10.scanning;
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
      if (status == ConnectionStatusV10.scanning) {
        status = ConnectionStatusV10.offline;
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
    _manualDisconnect = false;
    activeTv = device;
    errorMessage = null;
    thaiStatusNotice = 'กำลังส่งคำขอจับคู่ไปที่ ${device.displayName}...';
    status = ConnectionStatusV10.pairing;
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
      status = ConnectionStatusV10.offline;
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
    if (status == ConnectionStatusV10.pairing) {
      status = ConnectionStatusV10.offline;
      thaiStatusNotice = null;
      notifyListeners();
    }
  }

  Future<bool> connectRemote(TvDevice device, {bool isAutoReconnect = false}) async {
    _cancelReconnect();
    _manualDisconnect = false;
    activeTv = device;
    if (!isAutoReconnect) {
      _reconnectAttempt = 0;
      errorMessage = null;
      status = ConnectionStatusV10.connecting;
      thaiStatusNotice = 'กำลังต่อกับ ${device.displayName}...';
      notifyListeners();
    }
    _remoteSplitter.clear();

    try {
      _remoteReadyCompleter = Completer<void>();
      await _transport.connectSocket(_remoteChannel, device.ip, 6466);
      await _remoteReadyCompleter!.future.timeout(const Duration(seconds: 10));
      _reconnectAttempt = 0;
      status = ConnectionStatusV10.connected;
      _resetWatchdog();
      _applyTvStateTransition();
      notifyListeners();
      return true;
    } catch (_) {
      _cancelWatchdog();
      status = ConnectionStatusV10.offline;
      isTvOn = false;
      _onTvUnavailable('ไม่สามารถเชื่อมต่อทีวีได้ (ทีวีอาจปิดอยู่)');
      _scheduleReconnectIfPaired();
      notifyListeners();
      return false;
    }
  }

  void setControlMode(ControlModeV10 mode) {
    _manualModeOverride = true;
    controlMode = mode;
    errorMessage = null;
    thaiStatusNotice = mode == ControlModeV10.ir
        ? 'สลับเป็นโหมดอินฟราเรด (IR) แบบแมนวลแล้ว'
        : 'สลับเป็นโหมด Wi-Fi แบบแมนวลแล้ว';
    notifyListeners();
    if (mode == ControlModeV10.wifi &&
        status != ConnectionStatusV10.connected &&
        activeTv != null &&
        pairedIps.contains(activeTv!.ip)) {
      unawaited(connectRemote(activeTv!));
    }
  }

  void _onHardwareKeyEvent(String key) {
    if (_disposed || !hardwareVolumeEnabled) return;
    if (key == 'volumeUp') {
      unawaited(sendKey(RemoteKeyCodeV4.volumeUp, irFallback: IrAction.volumeUp));
    } else if (key == 'volumeDown') {
      unawaited(sendKey(RemoteKeyCodeV4.volumeDown, irFallback: IrAction.volumeDown));
    }
  }

  Future<void> setUseTouchpad(bool enabled) async {
    if (useTouchpad == enabled) return;
    useTouchpad = enabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefUseTouchpad, enabled);
  }

  Future<void> setHardwareVolumeEnabled(bool enabled) async {
    hardwareVolumeEnabled = enabled;
    notifyListeners();
    await _transport.setInterceptVolumeKeys(enabled);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefHwVolEnabled, enabled);
  }

  Future<bool> saveMacAddress(String rawMac) async {
    final normalized = WolSenderV10.normalizeMac(rawMac);
    if (normalized == null) {
      errorMessage = 'รูปแบบ MAC Address ไม่ถูกต้อง (เช่น 10:2D:41:73:29:E5)';
      notifyListeners();
      return false;
    }
    savedMacAddress = normalized;
    errorMessage = null;
    thaiStatusNotice = 'บันทึก MAC Address ($normalized) แล้ว';
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefTvMac, normalized);
    return true;
  }

  Future<bool> wakeTvViaWol({bool silent = false}) async {
    final normalized = WolSenderV10.normalizeMac(savedMacAddress);
    if (normalized == null) {
      if (!silent) {
        errorMessage = 'ยังไม่ได้ตั้งค่า MAC Address ของทีวี';
        notifyListeners();
      }
      return false;
    }
    final ok = await _transport.sendWakeOnLan(normalized, tvIp: activeTv?.ip);
    if (!silent) {
      thaiStatusNotice = ok
          ? 'ส่งสัญญาณปลุกทีวี (WoL) ไปที่ $normalized แล้ว'
          : 'ส่งสัญญาณ Wake-on-LAN ไม่สำเร็จ';
      notifyListeners();
    }
    return ok;
  }

  Future<void> sendKey(
    int keyCode, {
    IrAction? irFallback,
    int direction = RemoteDirectionV4.short,
  }) async {
    if (keyCode == RemoteKeyCodeV4.power &&
        (!isTvOn || status != ConnectionStatusV10.connected) &&
        WolSenderV10.normalizeMac(savedMacAddress) != null) {
      unawaited(wakeTvViaWol(silent: true));
    }

    if (controlMode == ControlModeV10.ir) {
      if (irFallback != null) {
        await sendIr(irFallback);
      } else {
        errorMessage = 'ปุ่มนี้ใช้ได้เฉพาะโหมด Wi-Fi';
        notifyListeners();
      }
      return;
    }

    if (status != ConnectionStatusV10.connected) {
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
      status = ConnectionStatusV10.offline;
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

  Future<void> openTvSettings({
    Duration stepDelay = const Duration(milliseconds: 250),
  }) async {
    if (controlMode == ControlModeV10.ir) {
      await sendIr(IrAction.menu);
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
    if (controlMode == ControlModeV10.ir) {
      errorMessage = 'การพิมพ์ข้อความรองรับเฉพาะโหมด Wi-Fi';
      notifyListeners();
      return;
    }
    if (status != ConnectionStatusV10.connected) {
      errorMessage = 'กรุณาเชื่อมต่อทีวีผ่าน Wi-Fi ก่อนส่งข้อความ';
      notifyListeners();
      return;
    }
    final bytes = frameMessage(
      RemoteCodecV4.encodeImeBatchEdit(
        text: text,
        imeCounter: _imeCounter,
        fieldCounter: _imeFieldCounter,
      ),
    );
    await _transport.sendBytes(_remoteChannel, bytes);
  }

  Future<void> sendBackspace() => sendKey(RemoteKeyCodeV4.del);

  Future<void> sendEnter() => sendKey(RemoteKeyCodeV4.enter);

  void onAppResumed() {
    if (_disposed || _manualDisconnect) return;
    final tv = activeTv;
    if (tv == null || !pairedIps.contains(tv.ip)) return;
    if (status == ConnectionStatusV10.offline) {
      _cancelReconnect();
      unawaited(connectRemote(tv, isAutoReconnect: true));
    }
  }

  Future<void> toggleVoiceSearch() async {
    if (isVoiceListening) return;
    if (controlMode == ControlModeV10.ir) {
      errorMessage = 'สั่งงานด้วยเสียงรองรับเฉพาะโหมด Wi-Fi';
      notifyListeners();
      return;
    }
    if (status != ConnectionStatusV10.connected) {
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
        'prime_video': ['ไพรม์', 'prime'],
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

  Future<void> launchApp(
    AppShortcutV2 shortcut, {
    Duration stepDelay = const Duration(milliseconds: 220),
  }) async {
    if (controlMode == ControlModeV10.ir) {
      errorMessage = 'เปิดแอปทางลัดรองรับเฉพาะโหมด Wi-Fi';
      notifyListeners();
      return;
    }
    if (status != ConnectionStatusV10.connected) {
      if (activeTv != null && pairedIps.contains(activeTv!.ip)) {
        final ok = await connectRemote(activeTv!);
        if (!ok) return;
      } else {
        errorMessage = 'ยังไม่ได้จับคู่ทีวี กรุณากด "เริ่มจับคู่" ก่อนเปิดแอป';
        notifyListeners();
        return;
      }
    }

    if (shortcut.launchStrategy == AppLaunchStrategy.appLink && shortcut.appLink.isNotEmpty) {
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
    if (index < 0 || index >= 4) return;
    final updated = List<AppShortcutV2>.from(shortcuts);
    updated[index] = shortcut;
    shortcuts = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefShortcuts, AppShortcutV2.encodeList(shortcuts));
    notifyListeners();
  }

  void clearError() {
    errorMessage = null;
    notifyListeners();
  }

  void _onTvUnavailable(String reason) {
    _wasTvOffOrOffline = true;
    if (hasIr && !_manualModeOverride) {
      controlMode = ControlModeV10.ir;
      thaiStatusNotice = '$reason ระบบสลับไปใช้โหมด IR อัตโนมัติ';
      errorMessage = null;
    } else {
      thaiStatusNotice = '$reason กำลังรอเชื่อมต่อใหม่...';
    }
  }

  void _applyTvStateTransition() {
    if (status == ConnectionStatusV10.connected && !isTvOn) {
      _wasTvOffOrOffline = true;
      if (hasIr && !_manualModeOverride) {
        controlMode = ControlModeV10.ir;
        thaiStatusNotice = 'ทีวีปิดอยู่ ระบบสลับไปใช้โหมด IR อัตโนมัติ';
      }
      return;
    }
    if (status == ConnectionStatusV10.connected && isTvOn && _wasTvOffOrOffline) {
      _wasTvOffOrOffline = false;
      _manualModeOverride = false;
      if (controlMode != ControlModeV10.wifi) {
        controlMode = ControlModeV10.wifi;
        thaiStatusNotice = 'ทีวีกลับมาออนไลน์แล้ว สลับกลับโหมด Wi-Fi อัตโนมัติ';
      } else {
        thaiStatusNotice = null;
      }
      errorMessage = null;
    } else if (status == ConnectionStatusV10.connected && isTvOn) {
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
    if (_disposed || status != ConnectionStatusV10.connected) return;
    _watchdogTimer = Timer(watchdogTimeout, () {
      if (_disposed || status != ConnectionStatusV10.connected) return;
      unawaited(_transport.closeSocket(_remoteChannel));
      status = ConnectionStatusV10.offline;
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

  void _onSocketEvent(TvSocketEventV10 event) {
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
        if (status == ConnectionStatusV10.connected) {
          status = ConnectionStatusV10.offline;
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
        status = ConnectionStatusV10.connected;
        _resetWatchdog();
        _applyTvStateTransition();
        notifyListeners();
      case RemoteMessageKindV4.pingRequest:
        unawaited(
          _transport.sendBytes(
            _remoteChannel,
            frameMessage(RemoteCodecV4.encodePingResponse(msg.pingVal1 ?? 0)),
          ),
        );
      case RemoteMessageKindV4.setVolumeLevel:
        volumeLevel = msg.volumeLevel;
        volumeMax = msg.volumeMax;
        volumeMuted = msg.volumeMuted ?? false;
        notifyListeners();
      case RemoteMessageKindV4.imeKeyInject:
        if (msg.currentAppPackage != null && msg.currentAppPackage!.isNotEmpty) {
          currentAppPackage = msg.currentAppPackage;
        }
        if (msg.imeCounter != null) _imeCounter = msg.imeCounter!;
        if (msg.imeFieldCounter != null) _imeFieldCounter = msg.imeFieldCounter!;
        notifyListeners();
      case RemoteMessageKindV4.imeShowRequest:
      case RemoteMessageKindV4.imeBatchEdit:
        if (msg.imeCounter != null) _imeCounter = msg.imeCounter!;
        if (msg.imeFieldCounter != null) _imeFieldCounter = msg.imeFieldCounter!;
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
    _updateProgressSub?.cancel();
    _hwKeySub?.cancel();
    _socketSub?.cancel();
    unawaited(_transport.closeSocket(_pairingChannel));
    unawaited(_transport.closeSocket(_remoteChannel));
    super.dispose();
  }
}
