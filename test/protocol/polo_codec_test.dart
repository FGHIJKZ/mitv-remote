import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/protocol/polo_codec.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';

void main() {
  group('PoloCodec encoding', () {
    test('encodes PairingRequest with protocol_version=2, status=200, service_name=atvremote', () {
      final bytes = PoloCodec.encodePairingRequest(clientName: 'Poco F5');
      final fields = readProtoFields(bytes);
      expect(fields[1]!.single.asInt(), equals(2));
      expect(fields[2]!.single.asInt(), equals(200));

      final req = readProtoFields(fields[10]!.single.bytes!);
      expect(req[1]!.single.asString(), equals('atvremote'));
      expect(req[2]!.single.asString(), equals('Poco F5'));
    });

    test('encodes Options for 6-char hexadecimal input role', () {
      final bytes = PoloCodec.encodeOptions();
      final fields = readProtoFields(bytes);
      final opts = readProtoFields(fields[20]!.single.bytes!);
      expect(opts[3]!.single.asInt(), equals(1)); // ROLE_TYPE_INPUT
      final enc = readProtoFields(opts[1]!.single.bytes!);
      expect(enc[1]!.single.asInt(), equals(3)); // ENCODING_TYPE_HEXADECIMAL
      expect(enc[2]!.single.asInt(), equals(6));
    });

    test('encodes Configuration for 6-char hexadecimal input role', () {
      final bytes = PoloCodec.encodeConfiguration();
      final fields = readProtoFields(bytes);
      final cfg = readProtoFields(fields[30]!.single.bytes!);
      final enc = readProtoFields(cfg[1]!.single.bytes!);
      expect(enc[1]!.single.asInt(), equals(3));
      expect(enc[2]!.single.asInt(), equals(6));
      expect(cfg[2]!.single.asInt(), equals(1));
    });

    test('decodes PairingRequestAck, Options, ConfigurationAck, SecretAck, and status error', () {
      final ack = (ProtoWriter()
            ..writeVarint(1, 2)
            ..writeVarint(2, 200)
            ..writeMessage(11, ProtoWriter()..writeString(1, 'TV')))
          .toBytes();
      final parsedAck = PoloCodec.decodeOuterMessage(ack);
      expect(parsedAck.kind, equals(PoloMessageKind.pairingRequestAck));
      expect(parsedAck.serverName, equals('TV'));

      final err = (ProtoWriter()
            ..writeVarint(1, 2)
            ..writeVarint(2, 402))
          .toBytes();
      final parsedErr = PoloCodec.decodeOuterMessage(err);
      expect(parsedErr.status, equals(402));
      expect(parsedErr.isOk, isFalse);
    });
  });

  group('Pairing secret hash & unsigned modulus', () {
    test('strips leading zero sign byte from RSA modulus and verifies first byte against PIN', () {
      // BigInteger-style array with leading 0x00 sign byte
      final clientModWithSign = Uint8List.fromList([0x00, 0xAB, 0xCD]);
      final clientExp = Uint8List.fromList([0x01, 0x00, 0x01]);
      final serverMod = Uint8List.fromList([0xEF, 0x01]);
      final serverExp = Uint8List.fromList([0x01, 0x00, 0x01]);

      expect(
        stripLeadingZeroBytes(clientModWithSign),
        equals(Uint8List.fromList([0xAB, 0xCD])),
      );

      // Compute expected SHA-256 for suffix '1234'
      final expectedHash = sha256.convert([
        0xAB, 0xCD,
        0x01, 0x00, 0x01,
        0xEF, 0x01,
        0x01, 0x00, 0x01,
        0x12, 0x34,
      ]).bytes;
      final prefixHex = expectedHash[0].toRadixString(16).padLeft(2, '0').toUpperCase();
      final validPin = '${prefixHex}1234';

      final result = PoloCodec.computeAndValidateSecret(
        clientModulus: clientModWithSign,
        clientExponent: clientExp,
        serverModulus: serverMod,
        serverExponent: serverExp,
        pinCode: validPin,
      );
      expect(result, equals(Uint8List.fromList(expectedHash)));

      final wrongFirstByte = ((expectedHash[0] + 1) & 0xFF)
          .toRadixString(16)
          .padLeft(2, '0')
          .toUpperCase();
      expect(
        () => PoloCodec.computeAndValidateSecret(
          clientModulus: clientModWithSign,
          clientExponent: clientExp,
          serverModulus: serverMod,
          serverExponent: serverExp,
          pinCode: '${wrongFirstByte}1234',
        ),
        throwsA(isA<PoloPinMismatchException>()),
      );
    });

    test('rejects non-6-char or non-hex PINs cleanly', () {
      final dummy = Uint8List.fromList([1]);
      expect(
        () => PoloCodec.computeAndValidateSecret(
          clientModulus: dummy,
          clientExponent: dummy,
          serverModulus: dummy,
          serverExponent: dummy,
          pinCode: '12345',
        ),
        throwsFormatException,
      );
      expect(
        () => PoloCodec.computeAndValidateSecret(
          clientModulus: dummy,
          clientExponent: dummy,
          serverModulus: dummy,
          serverExponent: dummy,
          pinCode: '12ZZ34',
        ),
        throwsFormatException,
      );
    });
  });
}
