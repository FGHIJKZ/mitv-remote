import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_shortcut.dart';
import '../protocol/discovery_parser.dart';
import '../protocol/ir_patterns.dart';
import '../protocol/polo_codec.dart';
import '../protocol/proto_wire.dart';
import '../protocol/remote_codec.dart';

enum ControlMode { wifi, ir }

enum ConnectionStatus { disconnected, scanning, pairing, connecting, connected }

class TlsCertParams {
  const TlsCertParams({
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

class TvSocketEvent {
  const TvSocketEvent({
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

abstract interface class TvTransport {
  Stream<TvSocketEvent> get socketEvents;
  Future<List<TvDevice>> scanWifiTvs();
  Future<bool> hasIrEmitter();
  Future<void> transmitIr(IrPattern pattern);
  Future<void> connectSocket(String channelId, String host, int port);
  Future<void> sendBytes(String channelId, Uint8List bytes);
  Future<void> closeSocket(String channelId);
  Future<TlsCertParams> getCertParams(String channelId);
}

class MethodChannelTvTransport implements TvTransport {
  static const _tlsMethod = MethodChannel('tv_remote/tls');
  static const _tlsEvents = EventChannel('tv_remote/tls_events');
  static const _discovery = MethodChannel('tv_remote/discovery');
  static const _ir = MethodChannel('tv_remote/ir');

  Stream<TvSocketEvent>? _cachedEvents;

  @override
  Stream<TvSocketEvent> get socketEvents {
    _cachedEvents ??= _tlsEvents.receiveBroadcastStream().map((event) {
      final map = Map<Object?, Object?>.from(event as Map);
      return TvSocketEvent(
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
  Future<bool> hasIrEmitter() async {
    return (await _ir.invokeMethod<bool>('hasIrEmitter')) ?? false;
  }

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
  Future<TlsCertParams> getCertParams(String channelId) async {
    final res = Map<Object?, Object?>.from(
      (await _tlsMethod.invokeMethod<Map<Object?, Object?>>('getCertParams', {
        'channelId': channelId,
      }))!,
    );
    return TlsCertParams(
      clientModulus: res['clientModulus'] as Uint8List,
      clientExponent: res['clientExponent'] as Uint8List,
      serverModulus: res['serverModulus'] as Uint8List,
      serverExponent: res['serverExponent'] as Uint8List,
    );
  }
}

class RemoteController extends ChangeNotifier {
  RemoteController({TvTransport? transport})
      : _transport = transport ?? MethodChannelTvTransport();

  static const _prefSavedTv = 'saved_tv_device';
  static const _prefPairedIps = 'paired_tv_ips';
  static const _prefShortcuts = 'app_shortcuts_v1';
  static const String _pairingChannel = 'pairing';
  static const String _remoteChannel = 'remote';

  final TvTransport _transport;
  StreamSubscription<TvSocketEvent>? _socketSub;
  final FrameSplitter _pairingSplitter = FrameSplitter();
  final FrameSplitter _remoteSplitter = FrameSplitter();

  Completer<void>? _pairingPromptCompleter;
  Completer<void>? _pairingDoneCompleter;
  Completer<void>? _remoteReadyCompleter;

  List<TvDevice> discoveredTvs = const [];
  TvDevice? activeTv;
  Set<String> pairedIps = {};
  List<AppShortcut> shortcuts = AppShortcut.defaultFour();

  ControlMode controlMode = ControlMode.wifi;
  ConnectionStatus status = ConnectionStatus.disconnected;
  bool hasIr = false;
  bool isScanning = false;
  String? statusNotice;
  String? errorMessage;

  int? volumeLevel;
  int? volumeMax;
  bool volumeMuted = false;
  String? currentAppPackage;

  int _activeFeatures = RemoteFeature.defaultClientMask;
  int _imeCounter = 0;
  int _imeFieldCounter = 0;

  Future<void> init() async {
    _socketSub = _transport.socketEvents.listen(_onSocketEvent);
    hasIr = await _transport.hasIrEmitter();

    final prefs = await SharedPreferences.getInstance();
    shortcuts = AppShortcut.decodeList(prefs.getString(_prefShortcuts));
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
    if (status == ConnectionStatus.disconnected) {
      status = ConnectionStatus.scanning;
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
    } catch (e) {
      errorMessage = 'สแกน Wi-Fi ไม่สำเร็จ: $e';
    } finally {
      isScanning = false;
      if (status == ConnectionStatus.scanning) {
        status = ConnectionStatus.disconnected;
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
    activeTv = device;
    errorMessage = null;
    statusNotice = 'กำลังส่งคำขอจับคู่ไปที่ ${device.displayName}...';
    status = ConnectionStatus.pairing;
    _pairingSplitter.clear();
    notifyListeners();

    try {
      await _transport.connectSocket(_pairingChannel, device.ip, 6467);
      _pairingPromptCompleter = Completer<void>();
      final req = frameMessage(PoloCodec.encodePairingRequest(clientName: 'Poco F5 Remote'));
      await _transport.sendBytes(_pairingChannel, req);
      await _pairingPromptCompleter!.future.timeout(const Duration(seconds: 10));
      statusNotice = 'กรอกรหัส 6 หลักที่แสดงบนหน้าจอทีวี';
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = 'เริ่มจับคู่ไม่สำเร็จ: $e';
      status = ConnectionStatus.disconnected;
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
      errorMessage = e is PoloPinMismatchException || e is FormatException
          ? 'รหัส PIN ไม่ถูกต้อง (ตรวจตัวเลข/ตัวอักษร 6 หลักบนหน้าจอทีวี)'
          : 'ยืนยัน PIN ล้มเหลว: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> cancelPairing() async {
    await _transport.closeSocket(_pairingChannel);
    if (status == ConnectionStatus.pairing) {
      status = ConnectionStatus.disconnected;
      statusNotice = null;
      notifyListeners();
    }
  }

  Future<bool> connectRemote(TvDevice device) async {
    activeTv = device;
    errorMessage = null;
    status = ConnectionStatus.connecting;
    statusNotice = 'กำลังเชื่อมต่อ ${device.displayName}...';
    _remoteSplitter.clear();
    notifyListeners();

    try {
      _remoteReadyCompleter = Completer<void>();
      await _transport.connectSocket(_remoteChannel, device.ip, 6466);
      await _remoteReadyCompleter!.future.timeout(const Duration(seconds: 10));
      status = ConnectionStatus.connected;
      statusNotice = null;
      notifyListeners();
      return true;
    } catch (e) {
      status = ConnectionStatus.disconnected;
      errorMessage = 'เชื่อมต่อทีวีไม่สำเร็จ ($e)';
      notifyListeners();
      return false;
    }
  }

  void setControlMode(ControlMode mode) {
    controlMode = mode;
    errorMessage = null;
    notifyListeners();
  }

  Future<void> sendKey(
    int keyCode, {
    IrAction? irFallback,
    int direction = RemoteDirection.short,
  }) async {
    if (controlMode == ControlMode.ir) {
      if (irFallback != null) {
        await sendIr(irFallback);
      } else {
        errorMessage = 'ปุ่มนี้รองรับเฉพาะโหมด Wi-Fi';
        notifyListeners();
      }
      return;
    }

    if (status != ConnectionStatus.connected) {
      if (activeTv != null && pairedIps.contains(activeTv!.ip)) {
        final ok = await connectRemote(activeTv!);
        if (!ok) return;
      } else {
        errorMessage = 'กรุณาเลือกและจับคู่ทีวีก่อนใช้งาน';
        notifyListeners();
        return;
      }
    }

    try {
      final bytes = frameMessage(RemoteCodec.encodeKeyInject(keyCode, direction: direction));
      await _transport.sendBytes(_remoteChannel, bytes);
    } catch (e) {
      status = ConnectionStatus.disconnected;
      errorMessage = 'ส่งคำสั่งไม่สำเร็จ: $e';
      notifyListeners();
    }
  }

  Future<void> sendIr(IrAction action) async {
    if (!hasIr) {
      errorMessage = 'อุปกรณ์นี้ไม่มีตัวส่งอินฟราเรด (IR)';
      notifyListeners();
      return;
    }
    try {
      await _transport.transmitIr(IrPatterns.xiaomiTv(action));
    } catch (e) {
      errorMessage = 'ส่งสัญญาณ IR ไม่สำเร็จ: $e';
      notifyListeners();
    }
  }

  Future<void> sendText(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    if (controlMode == ControlMode.ir) {
      errorMessage = 'พิมพ์ข้อความรองรับเฉพาะโหมด Wi-Fi';
      notifyListeners();
      return;
    }
    if (status != ConnectionStatus.connected) {
      errorMessage = 'กรุณาเชื่อมต่อทีวีผ่าน Wi-Fi ก่อนส่งข้อความ';
      notifyListeners();
      return;
    }
    final bytes = frameMessage(
      RemoteCodec.encodeImeBatchEdit(
        text: trimmed,
        imeCounter: _imeCounter,
        fieldCounter: _imeFieldCounter,
      ),
    );
    await _transport.sendBytes(_remoteChannel, bytes);
  }

  Future<void> launchApp(AppShortcut shortcut) async {
    if (controlMode == ControlMode.ir) {
      errorMessage = 'เปิดแอปทางลัดรองรับเฉพาะโหมด Wi-Fi';
      notifyListeners();
      return;
    }
    if (status != ConnectionStatus.connected) {
      if (activeTv != null && pairedIps.contains(activeTv!.ip)) {
        final ok = await connectRemote(activeTv!);
        if (!ok) return;
      } else {
        errorMessage = 'กรุณาจับคู่ทีวีผ่าน Wi-Fi ก่อนเปิดแอป';
        notifyListeners();
        return;
      }
    }
    final bytes = frameMessage(RemoteCodec.encodeAppLinkLaunch(shortcut.appLink));
    await _transport.sendBytes(_remoteChannel, bytes);
  }

  Future<void> updateShortcut(int index, AppShortcut shortcut) async {
    if (index < 0 || index >= 4) return;
    final updated = List<AppShortcut>.from(shortcuts);
    updated[index] = shortcut;
    shortcuts = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefShortcuts, AppShortcut.encodeList(shortcuts));
    notifyListeners();
  }

  void clearError() {
    errorMessage = null;
    notifyListeners();
  }

  void _onSocketEvent(TvSocketEvent event) {
    if (event.channelId == _pairingChannel) {
      if (event.type == 'data' && event.bytes != null) {
        for (final frame in _pairingSplitter.addBytes(event.bytes!)) {
          _handlePairingFrame(frame);
        }
      } else if (event.type == 'closed' || event.type == 'error') {
        if (_pairingPromptCompleter != null && !_pairingPromptCompleter!.isCompleted) {
          _pairingPromptCompleter!.completeError(event.message ?? 'Pairing socket closed');
        }
        if (_pairingDoneCompleter != null && !_pairingDoneCompleter!.isCompleted) {
          _pairingDoneCompleter!.completeError(event.message ?? 'Pairing socket closed');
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
          _remoteReadyCompleter!.completeError(event.message ?? 'Remote connection closed');
        }
        if (status == ConnectionStatus.connected) {
          status = ConnectionStatus.disconnected;
          notifyListeners();
        }
      }
    }
  }

  void _handlePairingFrame(Uint8List frame) {
    final msg = PoloCodec.decodeOuterMessage(frame);
    if (!msg.isOk) {
      final err = Exception('TV pairing rejected (status ${msg.status})');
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
    final msg = RemoteCodec.decodeMessage(frame);
    switch (msg.kind) {
      case RemoteMessageKind.configure:
        final supported = msg.supportedFeatures ?? RemoteFeature.defaultClientMask;
        _activeFeatures = RemoteFeature.defaultClientMask & supported;
        unawaited(
          _transport.sendBytes(
            _remoteChannel,
            frameMessage(RemoteCodec.encodeConfigure(features: _activeFeatures)),
          ),
        );
      case RemoteMessageKind.setActive:
        unawaited(
          _transport.sendBytes(
            _remoteChannel,
            frameMessage(RemoteCodec.encodeSetActive(_activeFeatures)),
          ),
        );
      case RemoteMessageKind.start:
        if (_remoteReadyCompleter != null && !_remoteReadyCompleter!.isCompleted) {
          _remoteReadyCompleter!.complete();
        }
        status = ConnectionStatus.connected;
        notifyListeners();
      case RemoteMessageKind.pingRequest:
        unawaited(
          _transport.sendBytes(
            _remoteChannel,
            frameMessage(RemoteCodec.encodePingResponse(msg.pingVal1 ?? 0)),
          ),
        );
      case RemoteMessageKind.setVolumeLevel:
        volumeLevel = msg.volumeLevel;
        volumeMax = msg.volumeMax;
        volumeMuted = msg.volumeMuted ?? false;
        notifyListeners();
      case RemoteMessageKind.imeKeyInject:
        if (msg.currentAppPackage != null && msg.currentAppPackage!.isNotEmpty) {
          currentAppPackage = msg.currentAppPackage;
        }
        if (msg.imeCounter != null) _imeCounter = msg.imeCounter!;
        if (msg.imeFieldCounter != null) _imeFieldCounter = msg.imeFieldCounter!;
        notifyListeners();
      case RemoteMessageKind.imeShowRequest:
      case RemoteMessageKind.imeBatchEdit:
        if (msg.imeCounter != null) _imeCounter = msg.imeCounter!;
        if (msg.imeFieldCounter != null) _imeFieldCounter = msg.imeFieldCounter!;
      case RemoteMessageKind.error:
      case RemoteMessageKind.unknown:
        break;
    }
  }

  @override
  void dispose() {
    _socketSub?.cancel();
    unawaited(_transport.closeSocket(_pairingChannel));
    unawaited(_transport.closeSocket(_remoteChannel));
    super.dispose();
  }
}
