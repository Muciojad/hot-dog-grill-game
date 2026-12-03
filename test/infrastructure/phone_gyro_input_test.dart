import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/config/game_config.dart';
import 'package:hot_dog_grill/core/input/controller_input_source.dart';
import 'package:hot_dog_grill/infrastructure/input/phone_gyro_input.dart';
import 'package:sensors_plus/sensors_plus.dart';

const _g = PhoneGyroInput.standardGravity;
const _frameMs = 20;

const _config = InputConfig(
  tiltFullScaleG: 0.5,
  tiltDeadZone: 0.05,
  tiltFilterTimeConstantMs: 0,
  pushThresholdG: 1.2,
  pushCooldownMs: 250,
  virtualTiltRampPerSec: 6,
  gyroSampleTimeoutMs: 1000,
  bleTiltAxis: ImuAxis.x,
  bleTiltInverted: false,
);

final class _Harness {
  _Harness() {
    input = PhoneGyroInput(
      _config,
      accelerometer: accel.stream,
      gyroscope: gyro.stream,
    );
    input.frames.listen(frames.add);
  }

  final accel = StreamController<AccelerometerEvent>();
  final gyro = StreamController<GyroscopeEvent>();
  late final PhoneGyroInput input;
  final frames = <ControllerFrame>[];
  int _tMs = 0;

  DateTime _nextTime() => DateTime.fromMillisecondsSinceEpoch(_tMs += _frameMs);

  /// Phone flat on its back at rest unless overridden (m/s²).
  Future<void> accelSample({double x = 0, double y = 0, double z = _g}) async {
    accel.add(AccelerometerEvent(x, y, z, _nextTime()));
    await pumpEventQueue();
  }

  Future<void> gyroSample({double x = 0, double y = 0, double z = 0}) async {
    gyro.add(
      GyroscopeEvent(x, y, z, DateTime.fromMillisecondsSinceEpoch(_tMs)),
    );
    await pumpEventQueue();
  }
}

void main() {
  test('9.80665 m/s² on z is reported as 1 g', () async {
    final h = _Harness();
    h.accel.add(AccelerometerEvent(0, 0, 9.80665, h._nextTime()));
    await pumpEventQueue();
    expect(h.frames.single.az, closeTo(1.0, 1e-12));
  });

  // 0.25 g is half of tiltFullScaleG (0.5): (0.5 − 0.05) / (1 − 0.05).
  const halfScaleTilt = 0.45 / 0.95;

  test('lowering the right edge (negative x) gives positive tilt', () async {
    final h = _Harness();
    await h.accelSample(x: -0.25 * _g, z: 0.968 * _g);
    expect(h.frames.single.tiltX, closeTo(halfScaleTilt, 1e-9));
  });

  test('lowering the left edge (positive x) gives negative tilt', () async {
    final h = _Harness();
    await h.accelSample(x: 0.25 * _g, z: 0.968 * _g);
    expect(h.frames.single.tiltX, closeTo(-halfScaleTilt, 1e-9));
  });

  test('epoch-sized sensor timestamps keep cooldown working', () async {
    final h = _Harness().._tMs = 1764547200000;
    await h.accelSample();
    await h.accelSample(z: 3 * _g);
    await h.accelSample();
    await h.accelSample(z: 3 * _g);
    for (var i = 0; i < 12; i++) {
      await h.accelSample();
    }
    await h.accelSample(z: 3 * _g);
    expect(
      h.frames.where((f) => f.isPushTriggered).length,
      2,
      reason: 'second shove at +40 ms is inside the 250 ms cooldown',
    );
  });

  for (final bad in [double.nan, double.infinity]) {
    test(
      'gyro reading $bad is skipped and does not poison later frames',
      () async {
        final h = _Harness();
        await h.gyroSample(y: 0.3);
        await h.gyroSample(y: bad);
        await h.accelSample();
        await h.accelSample();
        expect(h.frames.map((f) => f.gx), [0.3, 0.3]);
      },
    );
  }

  test('non-finite accelerometer y or z emits no frame', () async {
    final h = _Harness();
    await h.accelSample(y: double.nan);
    await h.accelSample(z: double.infinity);
    expect(h.frames, isEmpty);
  });

  test('frame timestamp is the sensor event time', () async {
    final h = _Harness();
    await h.accelSample();
    await h.accelSample();
    expect(h.frames.map((f) => f.timestampMs), [_frameMs, 2 * _frameMs]);
  });

  test(
    'gx carries the latest tilt-axis rotation rate; 0 before any gyro event',
    () async {
      final h = _Harness();
      await h.accelSample();
      await h.gyroSample(x: 9, y: 0.7, z: 9);
      await h.accelSample();
      expect(h.frames.map((f) => f.gx), [0.0, 0.7]);
    },
  );

  test('gyro events alone emit no frames', () async {
    final h = _Harness();
    await h.gyroSample(y: 1);
    expect(h.frames, isEmpty);
  });

  test('NaN sample emits no frame and does not consume a seqNum', () async {
    final h = _Harness();
    await h.accelSample();
    await h.accelSample(x: double.nan);
    await h.accelSample();
    expect(h.frames.map((f) => f.seqNum), [0, 1]);
  });

  test('seqNum wraps after 65535 like the BLE uint16', () async {
    final h = _Harness();
    for (var i = 0; i < 65537; i++) {
      h.accel.add(AccelerometerEvent(0, 0, _g, h._nextTime()));
    }
    await pumpEventQueue();
    expect(h.frames.map((f) => f.seqNum).skip(65534), [65534, 65535, 0]);
  });

  test('a shove from the phone triggers Push once armed', () async {
    final h = _Harness();
    await h.accelSample();
    await h.accelSample(z: 3 * _g);
    expect(h.frames.map((f) => f.isPushTriggered), [false, true]);
  });

  test(
    'sensor stream errors are swallowed and later samples still work',
    () async {
      final h = _Harness();
      h.accel.addError(StateError('no sensor'));
      await pumpEventQueue();
      await h.accelSample();
      expect(h.frames, hasLength(1));
    },
  );

  test(
    'dispose closes the frame stream and cancels sensor subscriptions',
    () async {
      final h = _Harness();
      var done = false;
      h.input.frames.listen(null, onDone: () => done = true);

      await h.input.dispose();
      await pumpEventQueue();

      expect(done, isTrue);
      expect(h.accel.hasListener, isFalse);
      expect(h.gyro.hasListener, isFalse);
    },
  );

  test('concurrent and repeated dispose calls are safe', () async {
    final h = _Harness();
    await Future.wait([h.input.dispose(), h.input.dispose()]);
    await h.input.dispose();
  });
}
