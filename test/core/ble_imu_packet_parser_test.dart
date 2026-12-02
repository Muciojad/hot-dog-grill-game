import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/input/ble_imu_packet_parser.dart';
import 'package:hot_dog_grill/core/input/ble_protocol.dart';
import 'package:hot_dog_grill/core/input/controller_input_source.dart';

/// Raw Triki frame: header + int16 LE gyroXYZ, accelXYZ.
List<int> _frame({
  int gx = 0,
  int gy = 0,
  int gz = 0,
  int ax = 0,
  int ay = 0,
  int az = 0,
  List<int> header = const [0x22, 0x00],
}) {
  final data = ByteData(14)
    ..setUint8(0, header[0])
    ..setUint8(1, header[1]);
  final fields = [gx, gy, gz, ax, ay, az];
  for (var i = 0; i < fields.length; i++) {
    data.setInt16(2 + i * 2, fields[i], Endian.little);
  }
  return data.buffer.asUint8List();
}

Uint8List _bytes(List<List<int>> frames, {List<int> tail = const []}) =>
    Uint8List.fromList([...frames.expand((f) => f), ...tail]);

void main() {
  const parser = BleImuPacketParser();
  const degToRad = math.pi / 180;

  group('BleImuPacketParser', () {
    test('converts 2048 LSB to 1 g and 131 LSB to 1 deg/s', () {
      final r = parser
          .parse(_bytes([_frame(gx: 131, gy: -262, ax: 2048, ay: -1024)]))
          .single;

      expect(r.gyroX, closeTo(degToRad, 1e-12));
      expect(r.gyroY, closeTo(-2 * degToRad, 1e-12));
      expect(r.gyroZ, 0);
      expect(r.accelX, closeTo(1.0, 1e-12));
      expect(r.accelY, closeTo(-0.5, 1e-12));
      expect(r.accelZ, 0);
    });

    test('reads hand-written little-endian bytes in field order', () {
      final bytes = Uint8List.fromList([
        0x22, 0x00, //
        0x83, 0x00, // gyroX = 131
        0x00, 0x00, // gyroY
        0x00, 0x00, // gyroZ
        0x00, 0x08, // accelX = 2048
        0xFF, 0xFF, // accelY = -1
        0x00, 0xF8, // accelZ = -2048
      ]);

      final r = parser.parse(bytes).single;

      expect(r.gyroX, closeTo(degToRad, 1e-12));
      expect(r.accelX, closeTo(1.0, 1e-12));
      expect(r.accelY, closeTo(-1 / 2048, 1e-12));
      expect(r.accelZ, closeTo(-1.0, 1e-12));
    });

    test('handles int16 extremes as signed values', () {
      final r = parser
          .parse(_bytes([_frame(gx: 32767, ax: -32768, az: 32767)]))
          .single;

      expect(r.gyroX, closeTo(32767 / 131 * degToRad, 1e-9));
      expect(r.accelX, closeTo(-16.0, 1e-12));
      expect(r.accelZ, closeTo(32767 / 2048, 1e-12));
    });

    test('splits a notification with two frames, keeping their order', () {
      final readings = parser.parse(
        _bytes([_frame(ax: 2048), _frame(ax: -2048)]),
      );

      expect(readings.map((r) => r.accelX), [1.0, -1.0]);
    });

    test('ignores a trailing partial frame', () {
      final readings = parser.parse(
        _bytes([_frame(az: 2048)], tail: [0x22, 0x00, 0x01, 0x02, 0x03, 0x04]),
      );

      expect(readings.single.accelZ, 1.0);
    });

    for (final header in [
      [0x22, 0x01],
      [0x21, 0x00],
      [0x00, 0x22],
    ]) {
      test(
        'skips a frame with header $header, keeps the valid one next to it',
        () {
          final readings = parser.parse(
            _bytes([_frame(header: header, ax: 2048), _frame(ax: 1024)]),
          );

          expect(readings.single.accelX, 0.5);
        },
      );
    }

    for (final length in [0, 1, 2, 13]) {
      test('a $length-byte notification yields no frames', () {
        final bytes = Uint8List.fromList(
          _frame(az: 2048).take(length).toList(),
        );
        expect(parser.parse(bytes), isEmpty);
      });
    }

    test('parses a view with a non-zero offset into a larger buffer', () {
      final buffer = Uint8List(20)..fillRange(0, 20, 0xAA);
      buffer.setRange(3, 17, _frame(ay: 512));

      final r = parser.parse(Uint8List.sublistView(buffer, 3, 17)).single;

      expect(r.accelY, 0.25);
      expect(r.accelX, 0);
    });
  });

  group('BleProtocol', () {
    const expected = {
      ControllerFeedbackState.idle: 0,
      ControllerFeedbackState.cooking: 1,
      ControllerFeedbackState.sweetSpot: 2,
      ControllerFeedbackState.dangerOrBurnt: 3,
    };

    for (final state in ControllerFeedbackState.values) {
      test('encodes $state as the F0 opcode followed by its code', () {
        expect(expected, contains(state), reason: 'unmapped feedback state');
        expect(BleProtocol.encodeLedState(state), [0xF0, expected[state]]);
      });
    }

    test('start command matches the Triki protocol bytes', () {
      expect(BleProtocol.startStreamingCommand, [
        0x20, 0x10, 0x00, 0xD0, 0x07, 0x68, 0x00, 0x03, //
      ]);
    });

    test('NUS UUIDs are distinct lowercase 128-bit UUIDs', () {
      final uuids = [
        BleProtocol.serviceUuid,
        BleProtocol.rxCharUuid,
        BleProtocol.txCharUuid,
      ];
      final pattern = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
      );

      expect(uuids.toSet(), hasLength(3));
      for (final uuid in uuids) {
        expect(uuid, matches(pattern));
      }
    });

    for (final (name, supports) in <(String?, bool)>[
      ('Triki-M5', true),
      ('Triki-M5-2', true),
      ('Triki', false),
      ('Triki-1A2B', false),
      ('triki-m5', false),
      (null, false),
    ]) {
      test('supportsLed("$name") is $supports', () {
        expect(BleProtocol.supportsLed(name), supports);
      });
    }
  });
}
