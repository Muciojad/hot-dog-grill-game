import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/config/game_config.dart';
import 'package:hot_dog_grill/core/input/ble_frame_decoder.dart';

/// No cooldown and no filter, so only arming decides Push and tilt is direct.
InputConfig _config({ImuAxis axis = ImuAxis.x, bool inverted = false}) =>
    InputConfig(
      tiltFullScaleG: 0.5,
      tiltDeadZone: 0,
      tiltFilterTimeConstantMs: 0,
      pushThresholdG: 1.2,
      pushCooldownMs: 0,
      virtualTiltRampPerSec: 6,
      gyroSampleTimeoutMs: 1000,
      bleTiltAxis: axis,
      bleTiltInverted: inverted,
    );

const _oneG = 2048;
const _pushG = 3 * _oneG;

List<int> _frame({int ax = 0, int ay = 0, int az = _oneG, int gx = 0}) {
  final data = ByteData(14)
    ..setUint8(0, 0x22)
    ..setInt16(2, gx, Endian.little)
    ..setInt16(8, ax, Endian.little)
    ..setInt16(10, ay, Endian.little)
    ..setInt16(12, az, Endian.little);
  return data.buffer.asUint8List();
}

Uint8List _notification(List<List<int>> frames) =>
    Uint8List.fromList(frames.expand((f) => f).toList());

void main() {
  late BleFrameDecoder decoder;

  setUp(() => decoder = BleFrameDecoder(_config()));

  group('BleFrameDecoder', () {
    test('frame takes the arrival time and the parsed values', () {
      final frame = decoder
          .decode(_notification([_frame(ax: 512, gx: 131)]), arrivalMs: 1234)
          .single;

      expect(frame.timestampMs, 1234);
      expect(frame.ax, 0.25);
      expect(frame.az, 1.0);
      expect(frame.gx, closeTo(0.0174533, 1e-6));
      expect(frame.tiltX, 0.5);
    });

    test('seqNum counts frames locally from 0', () {
      final seqs = [
        for (var t = 0; t < 3; t++)
          ...decoder
              .decode(_notification([_frame()]), arrivalMs: t * 10)
              .map((f) => f.seqNum),
      ];
      expect(seqs, [0, 1, 2]);
    });

    test('seqNum wraps from 65535 to 0', () {
      for (var i = 0; i < 65535; i++) {
        decoder.decode(_notification([_frame()]), arrivalMs: 0);
      }
      final frames = decoder.decode(
        _notification([_frame(), _frame()]),
        arrivalMs: 0,
      );
      expect(frames.map((f) => f.seqNum), [65535, 0]);
    });

    test('frames batched in one notification share the arrival time', () {
      final frames = decoder.decode(
        _notification([_frame(ax: 512), _frame(ax: -512)]),
        arrivalMs: 500,
      );

      expect(frames.map((f) => f.timestampMs), [500, 500]);
      expect(frames.map((f) => f.ax), [0.25, -0.25]);
    });

    test('an impulse spanning a batched pair fires Push only once', () {
      decoder.decode(_notification([_frame()]), arrivalMs: 0);
      final frames = decoder.decode(
        _notification([_frame(az: _pushG), _frame(az: _pushG)]),
        arrivalMs: 10,
      );
      expect(frames.map((f) => f.isPushTriggered), [true, false]);
    });

    test('a notification without valid frames yields nothing', () {
      expect(decoder.decode(Uint8List(13), arrivalMs: 0), isEmpty);
      final badHeader = _frame()..[1] = 0x01;
      expect(decoder.decode(_notification([badHeader]), arrivalMs: 0), isEmpty);
      expect(
        decoder.decode(_notification([_frame()]), arrivalMs: 0).single.seqNum,
        0,
        reason: 'invalid frames must not consume sequence numbers',
      );
    });

    test('reset() restarts numbering and requires Push re-arming', () {
      decoder.decode(_notification([_frame(), _frame()]), arrivalMs: 0);
      decoder.reset();

      final first = decoder
          .decode(_notification([_frame(az: _pushG)]), arrivalMs: 0)
          .single;
      expect(first.seqNum, 0);
      expect(first.isPushTriggered, isFalse);

      decoder.decode(_notification([_frame()]), arrivalMs: 10);
      final armed = decoder
          .decode(_notification([_frame(az: _pushG)]), arrivalMs: 20)
          .single;
      expect(armed.isPushTriggered, isTrue);
    });
  });

  group('BleFrameDecoder axis mapping', () {
    // accel X = 0.25 g, Y = 0.5 g, Z = 0.75 g.
    final distinct = _notification([_frame(ax: 512, ay: 1024, az: 1536)]);

    for (final (axis, inverted, expectedAx) in [
      (ImuAxis.x, false, 0.25),
      (ImuAxis.y, false, 0.5),
      (ImuAxis.z, false, 0.75),
      (ImuAxis.x, true, -0.25),
      (ImuAxis.y, true, -0.5),
    ]) {
      test(
        'tilt axis $axis${inverted ? ' inverted' : ''} → ax $expectedAx',
        () {
          final frame = BleFrameDecoder(_config(axis: axis, inverted: inverted))
              .decode(distinct, arrivalMs: 0)
              .single;

          expect(frame.ax, expectedAx);
        },
      );
    }

    for (final axis in ImuAxis.values) {
      test('mapping to $axis keeps all three components (magnitude)', () {
        final frame = BleFrameDecoder(_config(axis: axis, inverted: true))
            .decode(distinct, arrivalMs: 0)
            .single;

        final squares = [frame.ax, frame.ay, frame.az].map((v) => v * v);
        expect(
          squares.reduce((a, b) => a + b),
          closeTo(0.25 * 0.25 + 0.5 * 0.5 + 0.75 * 0.75, 1e-12),
        );
      });
    }

    test('Push fires on a shove along the non-tilt axis', () {
      final d = BleFrameDecoder(_config(axis: ImuAxis.y))
        ..decode(_notification([_frame()]), arrivalMs: 0);
      final frame = d
          .decode(_notification([_frame(ax: _pushG)]), arrivalMs: 10)
          .single;
      expect(frame.isPushTriggered, isTrue);
    });
  });
}
