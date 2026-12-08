import 'dart:typed_data';

import 'proto_wire.dart';

abstract final class RemoteFeature {
  static const int ping = 1 << 0;
  static const int key = 1 << 1;
  static const int ime = 1 << 2;
  static const int voice = 1 << 3;
  static const int unknown1 = 1 << 4;
  static const int power = 1 << 5;
  static const int volume = 1 << 6;
  static const int appLink = 1 << 9;

  static const int defaultClientMask = ping | key | ime | power | volume | appLink;
}

abstract final class RemoteDirection {
  static const int unknown = 0;
  static const int startLong = 1;
  static const int endLong = 2;
  static const int short = 3;
}

abstract final class RemoteKeyCode {
  static const int home = 3;
  static const int back = 4;
  static const int key0 = 7;
  static const int key1 = 8;
  static const int key2 = 9;
  static const int key3 = 10;
  static const int key4 = 11;
  static const int key5 = 12;
  static const int key6 = 13;
  static const int key7 = 14;
  static const int key8 = 15;
  static const int key9 = 16;
  static const int dpadUp = 19;
  static const int dpadDown = 20;
  static const int dpadLeft = 21;
  static const int dpadRight = 22;
  static const int dpadCenter = 23;
  static const int volumeUp = 24;
  static const int volumeDown = 25;
  static const int power = 26;
  static const int menu = 82;
  static const int search = 84;
  static const int mediaPlayPause = 85;
  static const int mediaNext = 87;
  static const int mediaPrevious = 88;
  static const int mediaRewind = 89;
  static const int mediaFastForward = 90;
  static const int volumeMute = 164;
  static const int channelUp = 166;
  static const int channelDown = 167;
  static const int settings = 176;
  static const int tvInput = 178;

  static int? digitKeyCode(int digit) {
    if (digit < 0 || digit > 9) return null;
    return key0 + digit;
  }
}

enum RemoteMessageKind {
  configure,
  setActive,
  error,
  pingRequest,
  imeKeyInject,
  imeShowRequest,
  imeBatchEdit,
  start,
  setVolumeLevel,
  unknown,
}

class DecodedRemoteMessage {
  const DecodedRemoteMessage({
    required this.kind,
    this.supportedFeatures,
    this.deviceModel,
    this.deviceVendor,
    this.pingVal1,
    this.isOn,
    this.volumeLevel,
    this.volumeMax,
    this.volumeMuted,
    this.currentAppPackage,
    this.imeCounter,
    this.imeFieldCounter,
  });

  final RemoteMessageKind kind;
  final int? supportedFeatures;
  final String? deviceModel;
  final String? deviceVendor;
  final int? pingVal1;
  final bool? isOn;
  final int? volumeLevel;
  final int? volumeMax;
  final bool? volumeMuted;
  final String? currentAppPackage;
  final int? imeCounter;
  final int? imeFieldCounter;
}

/// Codec for Android TV Remote v2 session protocol (`remotemessage.proto`, port 6466).
abstract final class RemoteCodec {
  static Uint8List encodeConfigure({
    int features = RemoteFeature.defaultClientMask,
    String packageName = 'atvremote',
    String appVersion = '1.0.0',
  }) {
    final info = ProtoWriter()
      ..writeVarint(3, 1)
      ..writeString(4, '1')
      ..writeString(5, packageName)
      ..writeString(6, appVersion);
    final cfg = ProtoWriter()
      ..writeVarint(1, features)
      ..writeMessage(2, info);
    return (ProtoWriter()..writeMessage(1, cfg)).toBytes();
  }

  static Uint8List encodeSetActive(int activeFeatures) {
    final active = ProtoWriter()..writeVarint(1, activeFeatures);
    return (ProtoWriter()..writeMessage(2, active)).toBytes();
  }

  static Uint8List encodePingResponse(int val1) {
    final resp = ProtoWriter()..writeVarint(1, val1);
    return (ProtoWriter()..writeMessage(9, resp)).toBytes();
  }

  static Uint8List encodeKeyInject(
    int keyCode, {
    int direction = RemoteDirection.short,
  }) {
    final inject = ProtoWriter()
      ..writeVarint(1, keyCode)
      ..writeVarint(2, direction);
    return (ProtoWriter()..writeMessage(10, inject)).toBytes();
  }

  static Uint8List encodeImeBatchEdit({
    required String text,
    int imeCounter = 0,
    int fieldCounter = 0,
  }) {
    final imeObj = ProtoWriter()
      ..writeVarint(1, text.length)
      ..writeVarint(2, text.length)
      ..writeString(3, text);
    final editInfo = ProtoWriter()
      ..writeVarint(1, 1)
      ..writeMessage(2, imeObj);
    final batch = ProtoWriter()
      ..writeVarint(1, imeCounter)
      ..writeVarint(2, fieldCounter)
      ..writeMessage(3, editInfo);
    return (ProtoWriter()..writeMessage(21, batch)).toBytes();
  }

  static Uint8List encodeAppLinkLaunch(String appLink) {
    final req = ProtoWriter()..writeString(1, appLink);
    return (ProtoWriter()..writeMessage(90, req)).toBytes();
  }

  static DecodedRemoteMessage decodeMessage(Uint8List raw) {
    final root = readProtoFields(raw);

    if (root.containsKey(1)) {
      final cfg = readProtoFields(root[1]!.single.bytes ?? Uint8List(0));
      final infoBytes = cfg[2]?.firstOrNull?.bytes;
      final info = infoBytes == null ? const <int, List<ProtoField>>{} : readProtoFields(infoBytes);
      return DecodedRemoteMessage(
        kind: RemoteMessageKind.configure,
        supportedFeatures: cfg[1]?.firstOrNull?.asInt(),
        deviceModel: info[1]?.firstOrNull?.asString(),
        deviceVendor: info[2]?.firstOrNull?.asString(),
      );
    }
    if (root.containsKey(2)) {
      return const DecodedRemoteMessage(kind: RemoteMessageKind.setActive);
    }
    if (root.containsKey(3)) {
      return const DecodedRemoteMessage(kind: RemoteMessageKind.error);
    }
    if (root.containsKey(8)) {
      final ping = readProtoFields(root[8]!.single.bytes ?? Uint8List(0));
      return DecodedRemoteMessage(
        kind: RemoteMessageKind.pingRequest,
        pingVal1: ping[1]?.firstOrNull?.asInt() ?? 0,
      );
    }
    if (root.containsKey(20)) {
      final inject = readProtoFields(root[20]!.single.bytes ?? Uint8List(0));
      final appInfoBytes = inject[1]?.firstOrNull?.bytes;
      final statusBytes = inject[2]?.firstOrNull?.bytes;
      final appInfo = appInfoBytes == null ? const <int, List<ProtoField>>{} : readProtoFields(appInfoBytes);
      final status = statusBytes == null ? const <int, List<ProtoField>>{} : readProtoFields(statusBytes);
      return DecodedRemoteMessage(
        kind: RemoteMessageKind.imeKeyInject,
        imeCounter: appInfo[1]?.firstOrNull?.asInt(),
        currentAppPackage: appInfo[12]?.firstOrNull?.asString(),
        imeFieldCounter: status[1]?.firstOrNull?.asInt(),
      );
    }
    if (root.containsKey(22)) {
      final show = readProtoFields(root[22]!.single.bytes ?? Uint8List(0));
      final statusBytes = show[2]?.firstOrNull?.bytes;
      final status = statusBytes == null ? const <int, List<ProtoField>>{} : readProtoFields(statusBytes);
      return DecodedRemoteMessage(
        kind: RemoteMessageKind.imeShowRequest,
        imeFieldCounter: status[1]?.firstOrNull?.asInt(),
      );
    }
    if (root.containsKey(21)) {
      final batch = readProtoFields(root[21]!.single.bytes ?? Uint8List(0));
      return DecodedRemoteMessage(
        kind: RemoteMessageKind.imeBatchEdit,
        imeCounter: batch[1]?.firstOrNull?.asInt(),
        imeFieldCounter: batch[2]?.firstOrNull?.asInt(),
      );
    }
    if (root.containsKey(40)) {
      final start = readProtoFields(root[40]!.single.bytes ?? Uint8List(0));
      return DecodedRemoteMessage(
        kind: RemoteMessageKind.start,
        isOn: start[1]?.firstOrNull?.asBool() ?? false,
      );
    }
    if (root.containsKey(50)) {
      final vol = readProtoFields(root[50]!.single.bytes ?? Uint8List(0));
      return DecodedRemoteMessage(
        kind: RemoteMessageKind.setVolumeLevel,
        volumeMax: vol[6]?.firstOrNull?.asInt(),
        volumeLevel: vol[7]?.firstOrNull?.asInt(),
        volumeMuted: vol[8]?.firstOrNull?.asBool(),
      );
    }
    return const DecodedRemoteMessage(kind: RemoteMessageKind.unknown);
  }
}
