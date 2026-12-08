import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'proto_wire.dart';

class PoloPinMismatchException implements Exception {
  const PoloPinMismatchException([this.message = 'PIN verification hash mismatch']);
  final String message;

  @override
  String toString() => message;
}

enum PoloMessageKind {
  pairingRequestAck,
  options,
  configurationAck,
  secretAck,
  unknown,
}

class PoloOuterMessage {
  const PoloOuterMessage({
    required this.protocolVersion,
    required this.status,
    required this.kind,
    this.serverName,
  });

  final int protocolVersion;
  final int status;
  final PoloMessageKind kind;
  final String? serverName;

  bool get isOk => status == 200;
}

/// Strips leading 0x00 sign bytes produced by BigInteger.toByteArray() while keeping at least 1 byte.
Uint8List stripLeadingZeroBytes(Uint8List bytes) {
  var start = 0;
  while (start < bytes.length - 1 && bytes[start] == 0) {
    start++;
  }
  return Uint8List.sublistView(bytes, start);
}

List<int> _decodeHex(String hex) {
  final out = <int>[];
  for (var i = 0; i < hex.length; i += 2) {
    out.add(int.parse(hex.substring(i, i + 2), radix: 16));
  }
  return out;
}

/// Codec for Android TV Remote v2 pairing protocol (`polo.proto`, port 6467).
abstract final class PoloCodec {
  static const int statusOk = 200;
  static const int protocolVersion = 2;
  static const int roleInput = 1;
  static const int encodingHex = 3;

  static ProtoWriter _baseOuter() => ProtoWriter()
    ..writeVarint(1, protocolVersion)
    ..writeVarint(2, statusOk);

  static Uint8List encodePairingRequest({
    required String clientName,
    String serviceName = 'atvremote',
  }) {
    final req = ProtoWriter()
      ..writeString(1, serviceName)
      ..writeString(2, clientName);
    return (_baseOuter()..writeMessage(10, req)).toBytes();
  }

  static Uint8List encodeOptions() {
    final enc = ProtoWriter()
      ..writeVarint(1, encodingHex)
      ..writeVarint(2, 6);
    final opts = ProtoWriter()
      ..writeMessage(1, enc)
      ..writeVarint(3, roleInput);
    return (_baseOuter()..writeMessage(20, opts)).toBytes();
  }

  static Uint8List encodeConfiguration() {
    final enc = ProtoWriter()
      ..writeVarint(1, encodingHex)
      ..writeVarint(2, 6);
    final cfg = ProtoWriter()
      ..writeMessage(1, enc)
      ..writeVarint(2, roleInput);
    return (_baseOuter()..writeMessage(30, cfg)).toBytes();
  }

  static Uint8List encodeSecret(Uint8List secretHash) {
    final sec = ProtoWriter()..writeBytes(1, secretHash);
    return (_baseOuter()..writeMessage(40, sec)).toBytes();
  }

  static Uint8List computeAndValidateSecret({
    required Uint8List clientModulus,
    required Uint8List clientExponent,
    required Uint8List serverModulus,
    required Uint8List serverExponent,
    required String pinCode,
  }) {
    final normalized = pinCode.trim();
    if (normalized.length != 6 || !RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(normalized)) {
      throw const FormatException('Pairing PIN must be 6 hexadecimal characters');
    }

    final pinBytes = _decodeHex(normalized);
    final digest = sha256.convert([
      ...stripLeadingZeroBytes(clientModulus),
      ...stripLeadingZeroBytes(clientExponent),
      ...stripLeadingZeroBytes(serverModulus),
      ...stripLeadingZeroBytes(serverExponent),
      ...pinBytes.sublist(1),
    ]).bytes;

    if (digest[0] != pinBytes[0]) {
      throw const PoloPinMismatchException('Pairing PIN does not match TV certificate');
    }
    return Uint8List.fromList(digest);
  }

  static PoloOuterMessage decodeOuterMessage(Uint8List raw) {
    final fields = readProtoFields(raw);
    final version = fields[1]?.firstOrNull?.asInt() ?? 1;
    final status = fields[2]?.firstOrNull?.asInt() ?? 400;

    if (fields.containsKey(11)) {
      final ackFields = readProtoFields(fields[11]!.single.bytes ?? Uint8List(0));
      return PoloOuterMessage(
        protocolVersion: version,
        status: status,
        kind: PoloMessageKind.pairingRequestAck,
        serverName: ackFields[1]?.firstOrNull?.asString(),
      );
    }
    if (fields.containsKey(20)) {
      return PoloOuterMessage(
        protocolVersion: version,
        status: status,
        kind: PoloMessageKind.options,
      );
    }
    if (fields.containsKey(31)) {
      return PoloOuterMessage(
        protocolVersion: version,
        status: status,
        kind: PoloMessageKind.configurationAck,
      );
    }
    if (fields.containsKey(41)) {
      return PoloOuterMessage(
        protocolVersion: version,
        status: status,
        kind: PoloMessageKind.secretAck,
      );
    }
    return PoloOuterMessage(
      protocolVersion: version,
      status: status,
      kind: PoloMessageKind.unknown,
    );
  }
}
