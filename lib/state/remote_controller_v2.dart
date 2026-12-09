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
import '../protocol/remote_codec_v2.dart';

enum ControlModeV2 { wifi, ir }

enum ConnectionStatusV2 { offline, scanning, pairing, connecting, connected }

class TlsCertParamsV2 {
  const TlsCertParamsV2({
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

class TvSocketEventV2 {
  const TvSocketEventV2({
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

abstract interface class TvTransportV2 {
  Stream<TvSocketEventV2> get socketEvents;
  Future<List<TvDevice>> scanWifiTvs();
  Future<bool> hasIrEmitter();
  Future<void> transmitIr(IrPattern pattern);
  Future<void> connectSocket(String channelId, String host, int port);
  Future<void> sendBytes(String channelId, Uint8List bytes);
  Future<void> closeSocket(String channelId);
  Future<TlsCertParamsV2> getCertParams(String channelId);
}

class MethodChannelTvTransportV2 implements TvTransportV2 {
  static const _tlsMethod = MethodChannel('tv_remote/tls');
  static const _tlsEvents = EventChannel('tv_remote/tls_events');
  static const _discovery = MethodChannel('tv_remote/discovery');
  static const _ir = MethodChannel('tv_remote/ir');

  Stream<TvSocketEventV2>? _cachedEvents;

  @override
  Stream<TvSocketEventV2> get socketEvents {
    _cachedEvents ??= _tlsEvents.receiveBroadcastStream().map((event) {
      final map = Map<Object?, Object?>.from(event as Map);
      return TvSocketEventV2(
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
  Future<TlsCertParamsV2> getCertParams(String channelId) async {
    final res = Map<Object?, Object?>.from(
      (await _tlsMethod.invokeMethod<Map<Object?, Object?>>('getCertParams', {
        'channelId': channelId,
      }))!,
    );
    return TlsCertParamsV2(
      clientModulus: res['clientModulus'] as Uint8List,
      clientExponent: res['clientExponent'] as Uint8List,
      serverModulus: res['serverModulus'] as Uint8List,
      serverExponent: res['serverExponent'] as Uint8List,
    );
  }
}

class RemoteControllerV2 extends ChangeNotifier {
  RemoteControllerV2({
    TvTransportV2? transport,
    this.reconnectBaseDelay = const Duration(seconds: 3),
  }) : _transport = transport ?? MethodChannelTvTransportV2();

  static const _prefSavedTv = 'saved_tv_device_v2';
  static const _prefPairedIps = 'paired_tv_ips_v2';
  static const _prefShortcuts = 'app_shortcuts_v2';
  static const String _pairingChannel = 'pairing';
  static const String _remoteChannel = 'remote';

  final TvTransportV2 _transport;
  final Duration reconnectBaseDelay;

  StreamSubscription<TvSocketEventV2>? _socketSub;
  final FrameSplitter _pairingSplitter = FrameSplitter();
  final FrameSplitter _remoteSplitter = FrameSplitter();

  Completer<void>? _pairingPromptCompleter;
  Completer<void>? _pairingDoneCompleter;
  Completer<void>? _remoteReadyCompleter;
  Timer? _reconnectTimer;
  int _reconnectAttempt = 0;
  bool _manualDisconnect = false;
  bool _disposed = false;

  List<TvDevice> discoveredTvs = const [];
  TvDevice? activeTv;
  Set<String> pairedIps = {};
  List<AppShortcutV2> shortcuts = AppShortcutV2.defaultFour();

  ControlModeV2 controlMode = ControlModeV2.wifi;
  ConnectionStatusV2 status = ConnectionStatusV2.offline;
  bool hasIr = false;
  bool isScanning = false;
  bool isTvOn = false;
  String? thaiStatusNotice;
  String? errorMessage;

  int? volumeLevel;
  int? volumeMax;
  bool volumeMuted = false;
  String? currentAppPackage;

  int _activeFeatures = RemoteFeatureV2.defaultClientMask;
  int _imeCounter = 0;
  int _imeFieldCounter = 0;

  String get connectionBadgeThai => switch (status) {
        ConnectionStatusV2.connected => 'ออนไลน์',
        ConnectionStatusV2.connecting || ConnectionStatusV2.scanning => 'กำลังต่อ',
        ConnectionStatusV2.pairing => 'กำลังจับคู่',
        ConnectionStatusV2.offline => 'ออฟไลน์',
      };

  String get currentAppTitle => AppShortcutV2.friendlyAppName(currentAppPackage);

  Future<void> init() async {
    _socketSub = _transport.socketEvents.listen(_onSocketEvent);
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

    if (activeTv != null && pairedIps.contains(activeTv!.ip)) {
      unawaited(connectRemote(activeTv!));
    }
  }

  Future<void> scanWifi() async {
    isScanning = true;
    errorMessage = null;
    thaiStatusNotice = 'กำลังค้นหาทีวีในวง Wi-Fi เดียวกัน...';
    if (status == ConnectionStatusV2.offline) {
      status = ConnectionStatusV2.scanning;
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
      if (status == ConnectionStatusV2.scanning) {
        status = ConnectionStatusV2.offline;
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
    _manualDisconnect = false;
    activeTv = device;
    errorMessage = null;
    thaiStatusNotice = 'กำลังส่งคำขอจับคู่ไปที่ ${device.displayName}...';
    status = ConnectionStatusV2.pairing;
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
      status = ConnectionStatusV2.offline;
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
    if (status == ConnectionStatusV2.pairing) {
      status = ConnectionStatusV2.offline;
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
    }
    status = ConnectionStatusV2.connecting;
    thaiStatusNotice = isAutoReconnect
        ? 'กำลังต่อใหม่กับ ${device.displayName} (ครั้งที่ $_reconnectAttempt)...'
        : 'กำลังต่อกับ ${device.displayName}...';
    _remoteSplitter.clear();
    notifyListeners();

    try {
      _remoteReadyCompleter = Completer<void>();
      await _transport.connectSocket(_remoteChannel, device.ip, 6466);
      await _remoteReadyCompleter!.future.timeout(const Duration(seconds: 10));
      _reconnectAttempt = 0;
      status = ConnectionStatusV2.connected;
      thaiStatusNotice = null;
      errorMessage = null;
      notifyListeners();
      return true;
    } on TimeoutException {
      status = ConnectionStatusV2.offline;
      errorMessage = 'เชื่อมต่อทีวีหมดเวลา: ทีวีอาจปิดอยู่หรือสัญญาณ Wi-Fi ขาดหาย';
      _scheduleReconnectIfPaired();
      notifyListeners();
      return false;
    } catch (_) {
      status = ConnectionStatusV2.offline;
      errorMessage = 'ไม่สามารถเชื่อมต่อทีวีได้: ทีวีอาจปิดอยู่หรือไม่ได้ต่อ Wi-Fi เดียวกัน';
      _scheduleReconnectIfPaired();
      notifyListeners();
      return false;
    }
  }

  void setControlMode(ControlModeV2 mode) {
    controlMode = mode;
    errorMessage = null;
    notifyListeners();
  }

  Future<void> sendKey(
    int keyCode, {
    IrAction? irFallback,
    int direction = RemoteDirectionV2.short,
  }) async {
    if (controlMode == ControlModeV2.ir) {
      if (irFallback != null) {
        await sendIr(irFallback);
      } else {
        errorMessage = 'ปุ่มนี้ใช้ได้เฉพาะโหมด Wi-Fi';
        notifyListeners();
      }
      return;
    }

    if (status != ConnectionStatusV2.connected) {
      if (activeTv != null && pairedIps.contains(activeTv!.ip)) {
        final ok = await connectRemote(activeTv!);
        if (!ok) return;
      } else {
        errorMessage = 'ยังไม่ได้จับคู่ทีวี กรุณากดปุ่ม "เริ่มจับคู่" ก่อนใช้งาน';
        notifyListeners();
        return;
      }
    }

    try {
      final bytes = frameMessage(RemoteCodecV2.encodeKeyInject(keyCode, direction: direction));
      await _transport.sendBytes(_remoteChannel, bytes);
    } catch (_) {
      status = ConnectionStatusV2.offline;
      thaiStatusNotice = 'การเชื่อมต่อทีวีหลุด กำลังเชื่อมต่อใหม่...';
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

  Future<void> sendText(String text) async {
    if (text.isEmpty) return;
    if (controlMode == ControlModeV2.ir) {
      errorMessage = 'การพิมพ์ข้อความรองรับเฉพาะโหมด Wi-Fi';
      notifyListeners();
      return;
    }
    if (status != ConnectionStatusV2.connected) {
      errorMessage = 'กรุณาเชื่อมต่อทีวีผ่าน Wi-Fi ก่อนส่งข้อความ';
      notifyListeners();
      return;
    }
    final bytes = frameMessage(
      RemoteCodecV2.encodeImeBatchEdit(
        text: text,
        imeCounter: _imeCounter,
        fieldCounter: _imeFieldCounter,
      ),
    );
    await _transport.sendBytes(_remoteChannel, bytes);
  }

  Future<void> sendBackspace() => sendKey(RemoteKeyCodeV2.del);

  Future<void> sendEnter() => sendKey(RemoteKeyCodeV2.enter);

  Future<void> launchApp(
    AppShortcutV2 shortcut, {
    Duration stepDelay = const Duration(milliseconds: 220),
  }) async {
    if (controlMode == ControlModeV2.ir) {
      errorMessage = 'เปิดแอปทางลัดรองรับเฉพาะโหมด Wi-Fi';
      notifyListeners();
      return;
    }
    if (status != ConnectionStatusV2.connected) {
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
        frameMessage(RemoteCodecV2.encodeAppLinkLaunch(shortcut.appLink)),
      );
      return;
    }

    // Home-row macro tested on Xiaomi MiTV-MOOQ1 (com.gathin.tvhome) over port 6466
    await sendKey(RemoteKeyCodeV2.home);
    if (stepDelay > Duration.zero) {
      await Future<void>.delayed(const Duration(milliseconds: 480));
    }
    for (var i = 0; i < shortcut.homeSlotIndex; i++) {
      await sendKey(RemoteKeyCodeV2.dpadRight);
      if (stepDelay > Duration.zero) {
        await Future<void>.delayed(stepDelay);
      }
    }
    await sendKey(RemoteKeyCodeV2.dpadCenter);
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

  void _cancelReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }

  void _scheduleReconnectIfPaired() {
    if (_disposed || _manualDisconnect) return;
    final tv = activeTv;
    if (tv == null || !pairedIps.contains(tv.ip)) return;
    if (_reconnectAttempt >= 5) {
      thaiStatusNotice = 'เชื่อมต่อไม่สำเร็จหลังลองใหม่ 5 ครั้ง กรุณาตรวจ Wi-Fi หรือเปิดทีวี';
      return;
    }
    _reconnectAttempt++;
    final delay = reconnectBaseDelay * _reconnectAttempt;
    _cancelReconnect();
    _reconnectTimer = Timer(delay, () {
      if (_disposed || _manualDisconnect) return;
      unawaited(connectRemote(tv, isAutoReconnect: true));
    });
  }

  void _onSocketEvent(TvSocketEventV2 event) {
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
        for (final frame in _remoteSplitter.addBytes(event.bytes!)) {
          _handleRemoteFrame(frame);
        }
      } else if (event.type == 'closed' || event.type == 'error') {
        if (_remoteReadyCompleter != null && !_remoteReadyCompleter!.isCompleted) {
          _remoteReadyCompleter!.completeError('การเชื่อมต่อถูกตัด');
        }
        if (status == ConnectionStatusV2.connected) {
          status = ConnectionStatusV2.offline;
          thaiStatusNotice = 'การเชื่อมต่อทีวีหลุด กำลังต่อใหม่อัตโนมัติ...';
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
    final msg = RemoteCodecV2.decodeMessage(frame);
    switch (msg.kind) {
      case RemoteMessageKindV2.configure:
        final supported = msg.supportedFeatures ?? RemoteFeatureV2.defaultClientMask;
        _activeFeatures = RemoteFeatureV2.defaultClientMask & supported;
        unawaited(
          _transport.sendBytes(
            _remoteChannel,
            frameMessage(RemoteCodecV2.encodeConfigure(features: _activeFeatures)),
          ),
        );
      case RemoteMessageKindV2.setActive:
        unawaited(
          _transport.sendBytes(
            _remoteChannel,
            frameMessage(RemoteCodecV2.encodeSetActive(_activeFeatures)),
          ),
        );
      case RemoteMessageKindV2.start:
        isTvOn = msg.isOn ?? true;
        if (_remoteReadyCompleter != null && !_remoteReadyCompleter!.isCompleted) {
          _remoteReadyCompleter!.complete();
        }
        status = ConnectionStatusV2.connected;
        thaiStatusNotice = null;
        notifyListeners();
      case RemoteMessageKindV2.pingRequest:
        unawaited(
          _transport.sendBytes(
            _remoteChannel,
            frameMessage(RemoteCodecV2.encodePingResponse(msg.pingVal1 ?? 0)),
          ),
        );
      case RemoteMessageKindV2.setVolumeLevel:
        volumeLevel = msg.volumeLevel;
        volumeMax = msg.volumeMax;
        volumeMuted = msg.volumeMuted ?? false;
        notifyListeners();
      case RemoteMessageKindV2.imeKeyInject:
        if (msg.currentAppPackage != null && msg.currentAppPackage!.isNotEmpty) {
          currentAppPackage = msg.currentAppPackage;
        }
        if (msg.imeCounter != null) _imeCounter = msg.imeCounter!;
        if (msg.imeFieldCounter != null) _imeFieldCounter = msg.imeFieldCounter!;
        notifyListeners();
      case RemoteMessageKindV2.imeShowRequest:
      case RemoteMessageKindV2.imeBatchEdit:
        if (msg.imeCounter != null) _imeCounter = msg.imeCounter!;
        if (msg.imeFieldCounter != null) _imeFieldCounter = msg.imeFieldCounter!;
      case RemoteMessageKindV2.error:
        errorMessage = 'ทีวีแจ้งข้อผิดพลาดในการรับคำสั่ง';
        notifyListeners();
      case RemoteMessageKindV2.voiceBegin:
      case RemoteMessageKindV2.voiceEnd:
      case RemoteMessageKindV2.unknown:
        break;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _manualDisconnect = true;
    _cancelReconnect();
    _socketSub?.cancel();
    unawaited(_transport.closeSocket(_pairingChannel));
    unawaited(_transport.closeSocket(_remoteChannel));
    super.dispose();
  }
}
