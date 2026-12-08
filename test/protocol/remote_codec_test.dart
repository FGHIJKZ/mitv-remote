import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/protocol/proto_wire.dart';
import 'package:tv_remote_app/protocol/remote_codec.dart';

void main() {
  group('RemoteCodec encoding', () {
    test('encodes RemoteConfigure with features and client info', () {
      final bytes = RemoteCodec.encodeConfigure(
        features: RemoteFeature.defaultClientMask,
        packageName: 'atvremote',
        appVersion: '1.0.0',
      );
      final root = readProtoFields(bytes);
      final cfg = readProtoFields(root[1]!.single.bytes!);
      expect(cfg[1]!.single.asInt(), equals(RemoteFeature.defaultClientMask));
      final info = readProtoFields(cfg[2]!.single.bytes!);
      expect(info[3]!.single.asInt(), equals(1));
      expect(info[4]!.single.asString(), equals('1'));
      expect(info[5]!.single.asString(), equals('atvremote'));
      expect(info[6]!.single.asString(), equals('1.0.0'));
    });

    test('encodes RemoteKeyInject for D-Pad, Power, Volume, and directions', () {
      final bytes = RemoteCodec.encodeKeyInject(
        RemoteKeyCode.dpadUp,
        direction: RemoteDirection.short,
      );
      final root = readProtoFields(bytes);
      final inject = readProtoFields(root[10]!.single.bytes!);
      expect(inject[1]!.single.asInt(), equals(19));
      expect(inject[2]!.single.asInt(), equals(3));
    });

    test('encodes RemoteAppLinkLaunchRequest on field 90', () {
      final bytes = RemoteCodec.encodeAppLinkLaunch('https://www.youtube.com');
      final root = readProtoFields(bytes);
      final req = readProtoFields(root[90]!.single.bytes!);
      expect(req[1]!.single.asString(), equals('https://www.youtube.com'));
    });

    test('encodes RemoteImeBatchEdit on field 21 with counters and text', () {
      final bytes = RemoteCodec.encodeImeBatchEdit(
        text: 'hello',
        imeCounter: 7,
        fieldCounter: 3,
      );
      final root = readProtoFields(bytes);
      final batch = readProtoFields(root[21]!.single.bytes!);
      expect(batch[1]!.single.asInt(), equals(7));
      expect(batch[2]!.single.asInt(), equals(3));
      final editInfo = readProtoFields(batch[3]!.single.bytes!);
      expect(editInfo[1]!.single.asInt(), equals(1));
      final imeObj = readProtoFields(editInfo[2]!.single.bytes!);
      expect(imeObj[1]!.single.asInt(), equals(5));
      expect(imeObj[2]!.single.asInt(), equals(5));
      expect(imeObj[3]!.single.asString(), equals('hello'));
    });

    test('encodes RemotePingResponse on field 9 with matching val1', () {
      final bytes = RemoteCodec.encodePingResponse(12345);
      final root = readProtoFields(bytes);
      final pong = readProtoFields(root[9]!.single.bytes!);
      expect(pong[1]!.single.asInt(), equals(12345));
    });
  });

  group('RemoteCodec decoding', () {
    test('decodes RemotePingRequest, RemoteStart, RemoteSetVolumeLevel, and RemoteImeKeyInject', () {
      final pingBytes = (ProtoWriter()
            ..writeMessage(8, ProtoWriter()..writeVarint(1, 999)))
          .toBytes();
      final ping = RemoteCodec.decodeMessage(pingBytes);
      expect(ping.kind, equals(RemoteMessageKind.pingRequest));
      expect(ping.pingVal1, equals(999));

      final startBytes = (ProtoWriter()
            ..writeMessage(40, ProtoWriter()..writeBool(1, true)))
          .toBytes();
      final start = RemoteCodec.decodeMessage(startBytes);
      expect(start.kind, equals(RemoteMessageKind.start));
      expect(start.isOn, isTrue);

      final volBytes = (ProtoWriter()
            ..writeMessage(
              50,
              ProtoWriter()
                ..writeVarint(6, 100)
                ..writeVarint(7, 25)
                ..writeBool(8, true),
            ))
          .toBytes();
      final vol = RemoteCodec.decodeMessage(volBytes);
      expect(vol.kind, equals(RemoteMessageKind.setVolumeLevel));
      expect(vol.volumeMax, equals(100));
      expect(vol.volumeLevel, equals(25));
      expect(vol.volumeMuted, isTrue);

      final imeBytes = (ProtoWriter()
            ..writeMessage(
              20,
              ProtoWriter()
                ..writeMessage(
                  1,
                  ProtoWriter()
                    ..writeVarint(1, 4)
                    ..writeString(12, 'com.netflix.ninja'),
                )
                ..writeMessage(2, ProtoWriter()..writeVarint(1, 9)),
            ))
          .toBytes();
      final ime = RemoteCodec.decodeMessage(imeBytes);
      expect(ime.kind, equals(RemoteMessageKind.imeKeyInject));
      expect(ime.currentAppPackage, equals('com.netflix.ninja'));
      expect(ime.imeCounter, equals(4));
      expect(ime.imeFieldCounter, equals(9));
    });
  });
}
