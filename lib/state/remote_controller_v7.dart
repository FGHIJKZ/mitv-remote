import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_shortcut_v2.dart';
import '../protocol/discovery_parser.dart';
import '../protocol/ir_patterns.dart';
import '../protocol/polo_codec.dart';
import '../protocol/proto_wire.dart';
import '../protocol/remote_codec_v4.dart';
import '../services/update_checker_v7.dart';

enum ControlModeV7 { wifi, ir }

enum ConnectionStatusV7 { offline, scanning, pairing, connecting, connected }

class TlsCertParamsV7 {
  const TlsCertParamsV7({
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

class TvSocketEventV7 {
  const TvSocketEventV7({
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

abstract interface class TvTransportV7 {
  Stream<TvSocketEventV7> get socketEvents;
  Stream<Uint8List> get voiceAudioChunks;
  Future<bool> startVoiceCapture();
  Future<void> stopVoiceCapture();
  Future<List<TvDevice>> scanWifiTvs();
  Future<bool> hasIrEmitter();
  Future<void> transmitIr(IrPattern pattern);
  Future<void> openUrl(String url);
  Future<void> connectSocket(String channelId, String host, int port);
  Future<void> sendBytes(String channelId, Uint8List bytes);
  Future<void> closeSocket(String channelId);
  Future<TlsCertParamsV7> getCertParams(String channelId);
}

class MethodChannelTvTransportV7 implements TvTransportV7 {
  static const _tlsMethod = MethodChannel('tv_remote/tls');
  static const _tlsEvents = EventChannel('tv_remote/tls_events');
  static const _discovery = MethodChannel('tv_remote/discovery');
  static const _ir = MethodChannel('tv_remote/ir');
  static const _system = MethodChannel('tv_remote/system');
  static const _voiceMethod = MethodChannel('tv_remote/voice');
  static const _voiceEvents = EventChannel('tv_remote/voice_events');

  Stream<TvSocketEventV7>? _cachedEvents;
  Stream<Uint8List>? _cachedVoiceChunks;

  @override
  Stream<Uint8List> get voiceAudioChunks {
    _cachedVoiceChunks ??= _voiceEvents
        .receiveBroadcastStream()
        .where((event) => event is Uint8List)
        .cast<Uint8List>()
        .asBroadcastStream();
    return _cachedVoiceChunks!;
  }

  @override
  Future<bool> startVoiceCapture() async =>
      (await _voiceMethod.invokeMethod<bool>('start')) ?? false;

  @override
  Future<void> stopVoiceCapture() async {
    await _voiceMethod.invokeMethod<void>('stop');
  }

  @override
  Stream<TvSocketEventV7> get socketEvents {
    _cachedEvents ??= _tlsEvents.receiveBroadcastStream().map((event) {
      final map = Map<Object?, Object?>.from(event as Map);
      return TvSocketEventV7(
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
  Future<TlsCertParamsV7> getCertParams(String channelId) async {
    final res = Map<Object?, Object?>.from(
      (await _tlsMethod.invokeMethod<Map<Object?, Object?>>('getCertParams', {
        'channelId': channelId,
      }))!,
    );
    return TlsCertParamsV7(
      clientModulus: res['clientModulus'] as Uint8List,
      clientExponent: res['clientExponent'] as Uint8List,
      serverModulus: res['serverModulus'] as Uint8List,
      serverExponent: res['serverExponent'] as Uint8List,
    );
  }
}

class RemoteControllerV7 extends ChangeNotifier {
  RemoteControllerV7({
    TvTransportV7? transport,
    UpdateCheckerV7? updateChecker,
    this.reconnectBaseDelay = const Duration(seconds: 4),
    this.watchdogTimeout = const Duration(seconds: 30),
  })  : _transport = transport ?? MethodChannelTvTransportV7(),
        _updateChecker = updateChecker ?? UpdateCheckerV7();

  static const _prefSavedTv = 'saved_tv_device_v3';
  static const _prefPairedIps = 'paired_tv_ips_v3';
  static const _prefShortcuts = 'app_shortcuts_v3';
  static const String _pairingChannel = 'pairing';
  static const String _remoteChannel = 'remote';

  final TvTransportV7 _transport;
  final UpdateCheckerV7 _updateChecker;
  final Duration reconnectBaseDelay;
  final Duration watchdogTimeout;

  StreamSubscription<TvSocketEventV7>? _socketSub;
  StreamSubscription<Uint8List>? _voiceSub;
  final FrameSplitter _pairingSplitter = FrameSplitter();
  final FrameSplitter _remoteSplitter = FrameSplitter();

  Completer<void>? _pairingPromptCompleter;
  Completer<void>? _pairingDoneCompleter;
  Completer<void>? _remoteReadyCompleter;
  Timer? _reconnectTimer;
  Timer? _watchdogTimer;
  Timer? _voiceFallbackTimer;
  Timer? _voiceMaxDurationTimer;
  int _reconnectAttempt = 0;
  bool _manualDisconnect = false;
  bool _manualModeOverride = false;
  bool _wasTvOffOrOffline = false;
  bool _disposed = false;
  static const int _voiceChunkMinBytes = 8192;
  static const int _voiceChunkMaxBytes = 20480;

  bool isVoiceListening = false;
  int? _voiceSessionId;
  bool _voiceReady = false;
  final BytesBuilder _voiceBuffer = BytesBuilder(copy: false);

  List<TvDevice> discoveredTvs = const [];
  TvDevice? activeTv;
  Set<String> pairedIps = {};
  List<AppShortcutV2> shortcuts = AppShortcutV2.defaultFour();

  ControlModeV7 controlMode = ControlModeV7.wifi;
  ConnectionStatusV7 status = ConnectionStatusV7.offline;
  bool hasIr = false;
  bool isScanning = false;
  bool isTvOn = false;
  String? thaiStatusNotice;
  String? errorMessage;

  AppUpdateInfoV7? availableUpdate;
  bool isCheckingUpdate = false;

  int? volumeLevel;
  int? volumeMax;
  bool volumeMuted = false;
  String? currentAppPackage;

  int _activeFeatures = RemoteFeatureV4.defaultClientMask;
  int _imeCounter = 0;
  int _imeFieldCounter = 0;

  String get connectionBadgeThai => switch (status) {
        ConnectionStatusV7.connected => isTvOn ? 'ออนไลน์' : 'ทีวีปิดอยู่',
        ConnectionStatusV7.connecting || ConnectionStatusV7.scanning => 'กำลังต่อ',
        ConnectionStatusV7.pairing => 'กำลังจับคู่',
        ConnectionStatusV7.offline => 'ออฟไลน์',
      };

  String get currentAppTitle => AppShortcutV2.friendlyAppName(currentAppPackage);

  Future<void> init() async {
    _socketSub = _transport.socketEvents.listen(_onSocketEvent);
    _voiceSub = _transport.voiceAudioChunks.listen(_onVoiceAudioChunk);
    hasIr = await _transport.hasIrEmitter();

    final prefs = await SharedPreferences.getInstance();
    shortcuts = AppShortcutV2.decodeList(prefs.getString(_prefShortcuts));
    pairedIps = (prefs.getStringList(_prefPairedIps) ?? const []).toSet();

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
        thaiStatusNotice = 'แอปเป็นเวอร์ชั่นล่าสุดแล้ว (${UpdateCheckerV7.currentVersionName})';
      }
    } finally {
      isCheckingUpdate = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> openUpdateDownload() async {
    final update = availableUpdate;
    if (update == null) return;
    await _transport.openUrl(update.apkUrl);
  }

  void dismissUpdateBanner() {
    availableUpdate = null;
    notifyListeners();
  }

  Future<void> scanWifi() async {
    isScanning = true;
    errorMessage = null;
    thaiStatusNotice = 'กำลังค้นหาทีวีในวง Wi-Fi เดียวกัน...';
    if (status == ConnectionStatusV7.offline) {
      status = ConnectionStatusV7.scanning;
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
      if (status == ConnectionStatusV7.scanning) {
        status = ConnectionStatusV7.offline;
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
    status = ConnectionStatusV7.pairing;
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
      status = ConnectionStatusV7.offline;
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
    if (status == ConnectionStatusV7.pairing) {
      status = ConnectionStatusV7.offline;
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
      status = ConnectionStatusV7.connecting;
      thaiStatusNotice = 'กำลังต่อกับ ${device.displayName}...';
      notifyListeners();
    }
    _remoteSplitter.clear();

    try {
      _remoteReadyCompleter = Completer<void>();
      await _transport.connectSocket(_remoteChannel, device.ip, 6466);
      await _remoteReadyCompleter!.future.timeout(const Duration(seconds: 10));
      _reconnectAttempt = 0;
      status = ConnectionStatusV7.connected;
      _resetWatchdog();
      _applyTvStateTransition();
      notifyListeners();
      return true;
    } catch (_) {
      _cancelWatchdog();
      status = ConnectionStatusV7.offline;
      isTvOn = false;
      _onTvUnavailable('ไม่สามารถเชื่อมต่อทีวีได้ (ทีวีอาจปิดอยู่)');
      _scheduleReconnectIfPaired();
      notifyListeners();
      return false;
    }
  }

  void setControlMode(ControlModeV7 mode) {
    _manualModeOverride = true;
    controlMode = mode;
    errorMessage = null;
    thaiStatusNotice = mode == ControlModeV7.ir
        ? 'สลับเป็นโหมดอินฟราเรด (IR) แบบแมนวลแล้ว'
        : 'สลับเป็นโหมด Wi-Fi แบบแมนวลแล้ว';
    notifyListeners();
    if (mode == ControlModeV7.wifi &&
        status != ConnectionStatusV7.connected &&
        activeTv != null &&
        pairedIps.contains(activeTv!.ip)) {
      unawaited(connectRemote(activeTv!));
    }
  }

  Future<void> sendKey(
    int keyCode, {
    IrAction? irFallback,
    int direction = RemoteDirectionV4.short,
  }) async {
    if (controlMode == ControlModeV7.ir) {
      if (irFallback != null) {
        await sendIr(irFallback);
      } else {
        errorMessage = 'ปุ่มนี้ใช้ได้เฉพาะโหมด Wi-Fi';
        notifyListeners();
      }
      return;
    }

    if (status != ConnectionStatusV7.connected) {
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
      status = ConnectionStatusV7.offline;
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
    if (controlMode == ControlModeV7.ir) {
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
    if (controlMode == ControlModeV7.ir) {
      errorMessage = 'การพิมพ์ข้อความรองรับเฉพาะโหมด Wi-Fi';
      notifyListeners();
      return;
    }
    if (status != ConnectionStatusV7.connected) {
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
    if (status == ConnectionStatusV7.offline) {
      _cancelReconnect();
      unawaited(connectRemote(tv, isAutoReconnect: true));
    }
  }

  Future<void> toggleVoiceSearch({
    Duration keyHoldDuration = const Duration(milliseconds: 250),
  }) async {
    if (isVoiceListening) {
      await stopVoiceSearch();
      return;
    }
    if (controlMode == ControlModeV7.ir) {
      errorMessage = 'สั่งงานด้วยเสียงผ่านไมค์รองรับเฉพาะโหมด Wi-Fi';
      notifyListeners();
      return;
    }
    if (status != ConnectionStatusV7.connected) {
      errorMessage = 'กรุณาเชื่อมต่อทีวีผ่าน Wi-Fi ก่อนสั่งงานด้วยเสียง';
      notifyListeners();
      return;
    }
    final ok = await _transport.startVoiceCapture();
    if (!ok) {
      errorMessage = 'กรุณาอนุญาตสิทธิ์ไมโครโฟนเพื่อสั่งงานด้วยเสียง';
      notifyListeners();
      return;
    }

    isVoiceListening = true;
    _voiceSessionId = null;
    _voiceReady = false;
    _voiceBuffer.clear();
    errorMessage = null;
    thaiStatusNotice = 'กำลังเปิดไมค์บนทีวี... พูดได้เลย (แตะอีกครั้งเพื่อหยุด)';
    notifyListeners();

    // MiTV-MOOQ1 requires KEYCODE_SEARCH START_LONG -> END_LONG to emit RemoteVoiceBegin
    await sendKey(RemoteKeyCodeV4.search, direction: RemoteDirectionV4.startLong);
    if (keyHoldDuration > Duration.zero) {
      await Future<void>.delayed(keyHoldDuration);
    }
    if (!isVoiceListening || _disposed) return;
    await sendKey(RemoteKeyCodeV4.search, direction: RemoteDirectionV4.endLong);

    _voiceFallbackTimer?.cancel();
    _voiceFallbackTimer = Timer(const Duration(milliseconds: 2500), () {
      if (!isVoiceListening || _voiceReady || _disposed) return;
      _voiceSessionId = 1;
      _voiceReady = true;
      unawaited(
        _transport.sendBytes(
          _remoteChannel,
          frameMessage(RemoteCodecV4.encodeVoiceBegin(1)),
        ),
      );
      _flushVoiceBuffer(padFinal: false);
    });

    _voiceMaxDurationTimer?.cancel();
    _voiceMaxDurationTimer = Timer(const Duration(seconds: 12), () {
      if (isVoiceListening && !_disposed) {
        unawaited(stopVoiceSearch());
      }
    });
  }

  Future<void> stopVoiceSearch({bool notifyTv = true}) async {
    _voiceFallbackTimer?.cancel();
    _voiceFallbackTimer = null;
    _voiceMaxDurationTimer?.cancel();
    _voiceMaxDurationTimer = null;

    final wasListening = isVoiceListening;
    final sessionId = _voiceSessionId;
    final wasReady = _voiceReady;

    if (wasListening) {
      await _transport.stopVoiceCapture();
      if (notifyTv && wasReady && sessionId != null && status == ConnectionStatusV7.connected) {
        _flushVoiceBuffer(padFinal: true);
        try {
          await _transport.sendBytes(
            _remoteChannel,
            frameMessage(RemoteCodecV4.encodeVoiceEnd(sessionId)),
          );
        } catch (_) {}
      }
    }

    _voiceBuffer.clear();
    isVoiceListening = false;
    _voiceReady = false;
    _voiceSessionId = null;

    if (wasListening) {
      if (thaiStatusNotice?.startsWith('กำลังฟังเสียง') == true ||
          thaiStatusNotice?.startsWith('กำลังเปิดไมค์') == true) {
        thaiStatusNotice = null;
      }
      if (!_disposed) notifyListeners();
    }
  }

  void _onVoiceAudioChunk(Uint8List chunk) {
    if (!isVoiceListening || _disposed || chunk.isEmpty) return;
    if (status != ConnectionStatusV7.connected) return;
    _voiceBuffer.add(chunk);
    if (_voiceReady && _voiceSessionId != null) {
      _flushVoiceBuffer(padFinal: false);
    }
  }

  void _flushVoiceBuffer({required bool padFinal}) {
    final sessionId = _voiceSessionId;
    if (sessionId == null || status != ConnectionStatusV7.connected) return;
    if (_voiceBuffer.isEmpty) return;

    final all = _voiceBuffer.takeBytes();
    var offset = 0;

    while (all.length - offset >= _voiceChunkMinBytes) {
      final remaining = all.length - offset;
      final size = remaining > _voiceChunkMaxBytes ? _voiceChunkMaxBytes : remaining;
      final slice = Uint8List.sublistView(all, offset, offset + size);
      offset += size;
      unawaited(
        _transport.sendBytes(
          _remoteChannel,
          frameMessage(RemoteCodecV4.encodeVoicePayload(sessionId, slice)),
        ),
      );
    }

    final leftover = all.length - offset;
    if (leftover > 0) {
      if (padFinal) {
        final padded = Uint8List(_voiceChunkMinBytes);
        padded.setRange(0, leftover, all, offset);
        unawaited(
          _transport.sendBytes(
            _remoteChannel,
            frameMessage(RemoteCodecV4.encodeVoicePayload(sessionId, padded)),
          ),
        );
      } else {
        _voiceBuffer.add(Uint8List.sublistView(all, offset));
      }
    }
  }

  Future<void> launchApp(
    AppShortcutV2 shortcut, {
    Duration stepDelay = const Duration(milliseconds: 220),
  }) async {
    if (controlMode == ControlModeV7.ir) {
      errorMessage = 'เปิดแอปทางลัดรองรับเฉพาะโหมด Wi-Fi';
      notifyListeners();
      return;
    }
    if (status != ConnectionStatusV7.connected) {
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
      controlMode = ControlModeV7.ir;
      thaiStatusNotice = '$reason ระบบสลับไปใช้โหมด IR อัตโนมัติ';
      errorMessage = null;
    } else {
      thaiStatusNotice = '$reason กำลังรอเชื่อมต่อใหม่...';
    }
  }

  void _applyTvStateTransition() {
    if (status == ConnectionStatusV7.connected && !isTvOn) {
      _wasTvOffOrOffline = true;
      if (hasIr && !_manualModeOverride) {
        controlMode = ControlModeV7.ir;
        thaiStatusNotice = 'ทีวีปิดอยู่ ระบบสลับไปใช้โหมด IR อัตโนมัติ';
      }
      return;
    }
    if (status == ConnectionStatusV7.connected && isTvOn && _wasTvOffOrOffline) {
      _wasTvOffOrOffline = false;
      _manualModeOverride = false;
      if (controlMode != ControlModeV7.wifi) {
        controlMode = ControlModeV7.wifi;
        thaiStatusNotice = 'ทีวีกลับมาออนไลน์แล้ว สลับกลับโหมด Wi-Fi อัตโนมัติ';
      } else {
        thaiStatusNotice = null;
      }
      errorMessage = null;
    } else if (status == ConnectionStatusV7.connected && isTvOn) {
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
    if (_disposed || status != ConnectionStatusV7.connected) return;
    _watchdogTimer = Timer(watchdogTimeout, () {
      if (_disposed || status != ConnectionStatusV7.connected) return;
      unawaited(_transport.closeSocket(_remoteChannel));
      status = ConnectionStatusV7.offline;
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

  void _onSocketEvent(TvSocketEventV7 event) {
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
        if (status == ConnectionStatusV7.connected) {
          if (isVoiceListening) {
            unawaited(stopVoiceSearch(notifyTv: false));
          }
          status = ConnectionStatusV7.offline;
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
        status = ConnectionStatusV7.connected;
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
      case RemoteMessageKindV4.voiceBegin:
        if (isVoiceListening) {
          _voiceFallbackTimer?.cancel();
          _voiceFallbackTimer = null;
          final sessionId = msg.voiceSessionId ?? 1;
          _voiceSessionId = sessionId;
          _voiceReady = true;
          thaiStatusNotice = 'กำลังส่งเสียงพูดไปที่ทีวี... แตะอีกครั้งเพื่อหยุด';
          unawaited(
            _transport.sendBytes(
              _remoteChannel,
              frameMessage(RemoteCodecV4.encodeVoiceBegin(sessionId)),
            ),
          );
          _flushVoiceBuffer(padFinal: false);
          notifyListeners();
        }
      case RemoteMessageKindV4.voiceEnd:
        if (isVoiceListening) {
          unawaited(stopVoiceSearch(notifyTv: false));
        }
      case RemoteMessageKindV4.error:
        errorMessage = 'ทีวีแจ้งข้อผิดพลาดในการรับคำสั่ง';
        notifyListeners();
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
    _voiceFallbackTimer?.cancel();
    _voiceMaxDurationTimer?.cancel();
    if (isVoiceListening) {
      isVoiceListening = false;
      unawaited(_transport.stopVoiceCapture());
    }
    _voiceSub?.cancel();
    _socketSub?.cancel();
    unawaited(_transport.closeSocket(_pairingChannel));
    unawaited(_transport.closeSocket(_remoteChannel));
    super.dispose();
  }
}
