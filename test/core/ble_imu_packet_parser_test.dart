import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/input/ble_imu_packet_parser.dart';
import 'package:hot_dog_grill/core/input/ble_protocol.dart';
import 'package:hot_dog_grill/core/input/controller_input_source.dart';

Uint8List _packet({
  int ax = 0,
  int ay = 0,
  int az = 0,
  int gx = 0,
  int timestampMs = 0,
  int seqNum = 0,
}) {
  final data = ByteData(14)
    ..setInt16(0, ax, Endian.little)
    ..setInt16(2, ay, Endian.little)
    ..setInt16(4, az, Endian.little)
    ..setInt16(6, gx, Endian.little)
    ..setUint32(8, timestampMs, Endian.little)
    ..setUint16(12, seqNum, Endian.little);
  return data.buffer.asUint8List();
}

void main() {
  const parser = BleImuPacketParser();

  group('BleImuPacketParser', () {
    test('decodes a valid packet with x1000 fixed-point scale', () {
      final sample = parser.parse(
        _packet(
          ax: 1000,
          ay: -500,
          az: 981,
          gx: -3142,
          timestampMs: 123456,
          seqNum: 42,
        ),
      )!;

      expect(sample.ax, closeTo(1.0, 1e-12));
      expect(sample.ay, closeTo(-0.5, 1e-12));
      expect(sample.az, closeTo(0.981, 1e-12));
      expect(sample.gx, closeTo(-3.142, 1e-12));
      expect(sample.timestampMs, 123456);
      expect(sample.seqNum, 42);
      expect(sample.isFinite, isTrue);
    });

    test('reads hand-written little-endian bytes', () {
      final bytes = Uint8List.fromList([
        0x01, 0x00, // ax = 1
        0x00, 0x01, // ay = 256
        0xFF, 0xFF, // az = -1
        0x18, 0xFC, // gx = -1000
        0x78, 0x56, 0x34, 0x12, // ts = 0x12345678
        0x34, 0x12, // seq = 0x1234
      ]);

      final sample = parser.parse(bytes)!;

      expect(sample.ax, closeTo(0.001, 1e-12));
      expect(sample.ay, closeTo(0.256, 1e-12));
      expect(sample.az, closeTo(-0.001, 1e-12));
      expect(sample.gx, closeTo(-1.0, 1e-12));
      expect(sample.timestampMs, 0x12345678);
      expect(sample.seqNum, 0x1234);
    });

    for (final length in [0, 1, 13, 15, 20]) {
      test('rejects a packet of $length bytes', () {
        expect(parser.parse(Uint8List(length)), isNull);
      });
    }

    test('handles int16 extremes as signed values', () {
      final sample = parser.parse(
        _packet(ax: 32767, ay: -32768, az: 32767, gx: -32768),
      )!;

      expect(sample.ax, closeTo(32.767, 1e-12));
      expect(sample.ay, closeTo(-32.768, 1e-12));
      expect(sample.az, closeTo(32.767, 1e-12));
      expect(sample.gx, closeTo(-32.768, 1e-12));
    });

    test('handles uint32 timestamp and uint16 seq extremes as unsigned', () {
      final sample = parser.parse(
        _packet(timestampMs: 0xFFFFFFFF, seqNum: 0xFFFF),
      )!;

      expect(sample.timestampMs, 4294967295);
      expect(sample.seqNum, 65535);
    });

    test('parses a view with a non-zero offset into a larger buffer', () {
      final buffer = Uint8List(20)..fillRange(0, 20, 0xAA);
      buffer.setRange(3, 17, _packet(ax: 250, seqNum: 7));

      final sample = parser.parse(Uint8List.sublistView(buffer, 3, 17))!;

      expect(sample.ax, closeTo(0.25, 1e-12));
      expect(sample.ay, 0);
      expect(sample.seqNum, 7);
    });
  });

  group('BleProtocol.encodeLedState', () {
    const expected = {
      ControllerFeedbackState.idle: 0,
      ControllerFeedbackState.cooking: 1,
      ControllerFeedbackState.sweetSpot: 2,
      ControllerFeedbackState.dangerOrBurnt: 3,
    };

    for (final state in ControllerFeedbackState.values) {
      test('encodes $state as a single protocol byte', () {
        expect(expected, contains(state), reason: 'unmapped feedback state');
        expect(BleProtocol.encodeLedState(state), [expected[state]]);
      });
    }

    test('protocol UUIDs are distinct lowercase 128-bit UUIDs', () {
      final uuids = [
        BleProtocol.serviceUuid,
        BleProtocol.imuNotifyCharUuid,
        BleProtocol.ledWriteCharUuid,
      ];
      final pattern = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
      );

      expect(uuids.toSet(), hasLength(3));
      for (final uuid in uuids) {
        expect(uuid, matches(pattern));
      }
    });
  });
}
