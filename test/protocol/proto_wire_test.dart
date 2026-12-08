import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';

void main() {
  group('varint encode/decode', () {
    test('encodes and decodes single and multi-byte varints', () {
      expect(encodeVarint(0), equals([0x00]));
      expect(encodeVarint(1), equals([0x01]));
      expect(encodeVarint(200), equals([0xC8, 0x01]));
      expect(encodeVarint(300), equals([0xAC, 0x02]));

      final decoded = decodeVarint(Uint8List.fromList([0xAC, 0x02, 0x99]));
      expect(decoded, isNotNull);
      expect(decoded!.value, equals(300));
      expect(decoded.bytesRead, equals(2));
    });

    test('returns null when varint is incomplete across chunk boundary', () {
      expect(decodeVarint(Uint8List.fromList([0xAC])), isNull);
      expect(decodeVarint(Uint8List(0)), isNull);
    });
  });

  group('FrameSplitter', () {
    test('reassembles split varint and split payload and multiple frames', () {
      final splitter = FrameSplitter();
      final msg1 = Uint8List.fromList([0x08, 0x02]);
      final msg2 = Uint8List.fromList(List.filled(130, 0x5A));
      final stream = <int>[
        ...frameMessage(msg1),
        ...frameMessage(msg2),
      ];

      // Feed 1 byte at a time so varint boundaries and payload boundaries split
      final frames = <Uint8List>[];
      for (final b in stream) {
        frames.addAll(splitter.addBytes(Uint8List.fromList([b])));
      }

      expect(frames.length, equals(2));
      expect(frames[0], equals(msg1));
      expect(frames[1], equals(msg2));
    });
  });

  group('ProtoWriter and ProtoReader', () {
    test('round-trips varint, string, bytes, and nested submessages', () {
      final inner = ProtoWriter()
        ..writeString(1, 'atvremote')
        ..writeString(2, 'Poco F5');
      final outer = ProtoWriter()
        ..writeVarint(1, 2)
        ..writeVarint(2, 200)
        ..writeBytes(10, inner.toBytes());

      final fields = readProtoFields(outer.toBytes());
      expect(fields[1]!.single.asInt(), equals(2));
      expect(fields[2]!.single.asInt(), equals(200));

      final innerFields = readProtoFields(fields[10]!.single.bytes!);
      expect(innerFields[1]!.single.asString(), equals('atvremote'));
      expect(innerFields[2]!.single.asString(), equals('Poco F5'));
    });

    test('skips 64-bit and 32-bit fixed wire types cleanly', () {
      final raw = Uint8List.fromList([
        0x09, 1, 2, 3, 4, 5, 6, 7, 8, // field 1 wireType 1 (64-bit)
        0x15, 1, 2, 3, 4, // field 2 wireType 5 (32-bit)
        0x18, 0x2A, // field 3 varint 42
      ]);
      final fields = readProtoFields(raw);
      expect(fields[3]!.single.asInt(), equals(42));
    });
  });
}
