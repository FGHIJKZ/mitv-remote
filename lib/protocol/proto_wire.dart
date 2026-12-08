import 'dart:convert';
import 'dart:typed_data';

class VarintResult {
  const VarintResult(this.value, this.bytesRead);
  final int value;
  final int bytesRead;
}

/// Encodes a non-negative integer as unsigned protobuf base-128 varint.
Uint8List encodeVarint(int value) {
  if (value < 0) {
    throw ArgumentError.value(value, 'value', 'Varint must be non-negative');
  }
  final out = <int>[];
  var v = value;
  while (v >= 0x80) {
    out.add((v & 0x7F) | 0x80);
    v >>= 7;
  }
  out.add(v);
  return Uint8List.fromList(out);
}

/// Decodes an unsigned varint from [data] starting at [offset].
/// Returns null if [data] ends before the varint finishes.
VarintResult? decodeVarint(Uint8List data, [int offset = 0]) {
  var result = 0;
  var shift = 0;
  var i = offset;
  while (i < data.length) {
    final byte = data[i++];
    result |= (byte & 0x7F) << shift;
    if ((byte & 0x80) == 0) {
      return VarintResult(result, i - offset);
    }
    shift += 7;
    if (shift >= 63) {
      throw const FormatException('Varint overflow');
    }
  }
  return null;
}

/// Prepends a varint length prefix to [payload].
Uint8List frameMessage(Uint8List payload) {
  final lenBytes = encodeVarint(payload.length);
  final out = Uint8List(lenBytes.length + payload.length);
  out.setRange(0, lenBytes.length, lenBytes);
  out.setRange(lenBytes.length, out.length, payload);
  return out;
}

/// Reassembles length-delimited varint-prefixed protobuf frames from TCP chunks.
class FrameSplitter {
  final BytesBuilder _buffer = BytesBuilder(copy: false);

  List<Uint8List> addBytes(Uint8List chunk) {
    if (chunk.isEmpty) return const [];
    _buffer.add(chunk);
    var bytes = _buffer.toBytes();
    final frames = <Uint8List>[];
    var offset = 0;

    while (offset < bytes.length) {
      final lenRes = decodeVarint(bytes, offset);
      if (lenRes == null) break;
      final payloadStart = offset + lenRes.bytesRead;
      final payloadEnd = payloadStart + lenRes.value;
      if (payloadEnd > bytes.length) break;
      frames.add(Uint8List.sublistView(bytes, payloadStart, payloadEnd));
      offset = payloadEnd;
    }

    if (offset > 0) {
      _buffer.clear();
      if (offset < bytes.length) {
        _buffer.add(Uint8List.sublistView(bytes, offset));
      }
    }
    return frames;
  }

  void clear() => _buffer.clear();
}

/// Minimal protobuf binary writer supporting varint (wire type 0) and length-delimited (wire type 2).
class ProtoWriter {
  final BytesBuilder _builder = BytesBuilder(copy: false);

  void writeVarint(int fieldNumber, int value) {
    _builder.add(encodeVarint((fieldNumber << 3) | 0));
    _builder.add(encodeVarint(value));
  }

  void writeBool(int fieldNumber, bool value) {
    writeVarint(fieldNumber, value ? 1 : 0);
  }

  void writeBytes(int fieldNumber, List<int> bytes) {
    _builder.add(encodeVarint((fieldNumber << 3) | 2));
    _builder.add(encodeVarint(bytes.length));
    _builder.add(bytes);
  }

  void writeString(int fieldNumber, String value) {
    writeBytes(fieldNumber, utf8.encode(value));
  }

  void writeMessage(int fieldNumber, ProtoWriter nested) {
    writeBytes(fieldNumber, nested.toBytes());
  }

  Uint8List toBytes() => _builder.toBytes();
}

class ProtoField {
  const ProtoField({this.varint, this.bytes});
  final int? varint;
  final Uint8List? bytes;

  int asInt() => varint ?? 0;
  bool asBool() => (varint ?? 0) != 0;
  String asString() => bytes == null ? '' : utf8.decode(bytes!, allowMalformed: true);
}

/// Decodes a protobuf message into a map of fieldNumber -> ordered list of ProtoField values.
Map<int, List<ProtoField>> readProtoFields(Uint8List data) {
  final out = <int, List<ProtoField>>{};
  var offset = 0;

  while (offset < data.length) {
    final tagRes = decodeVarint(data, offset);
    if (tagRes == null) {
      throw const FormatException('Truncated protobuf tag');
    }
    offset += tagRes.bytesRead;
    final fieldNumber = tagRes.value >> 3;
    final wireType = tagRes.value & 0x07;

    ProtoField field;
    switch (wireType) {
      case 0:
        final valRes = decodeVarint(data, offset);
        if (valRes == null) {
          throw const FormatException('Truncated protobuf varint');
        }
        offset += valRes.bytesRead;
        field = ProtoField(varint: valRes.value);
      case 1:
        if (offset + 8 > data.length) {
          throw const FormatException('Truncated 64-bit protobuf field');
        }
        offset += 8;
        field = const ProtoField();
      case 2:
        final lenRes = decodeVarint(data, offset);
        if (lenRes == null || offset + lenRes.bytesRead + lenRes.value > data.length) {
          throw const FormatException('Truncated length-delimited protobuf field');
        }
        final start = offset + lenRes.bytesRead;
        final end = start + lenRes.value;
        offset = end;
        field = ProtoField(bytes: Uint8List.sublistView(data, start, end));
      case 5:
        if (offset + 4 > data.length) {
          throw const FormatException('Truncated 32-bit protobuf field');
        }
        offset += 4;
        field = const ProtoField();
      default:
        throw FormatException('Unsupported protobuf wire type: $wireType');
    }
    (out[fieldNumber] ??= []).add(field);
  }
  return out;
}
