import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/config/game_config.dart';
import 'package:hot_dog_grill/core/input/controller_input_source.dart';
import 'package:hot_dog_grill/core/input/gesture_detector.dart';
import 'package:hot_dog_grill/core/input/imu_sample.dart';

const _frameMs = 20; // ~50 Hz, as in BLE Notify

InputConfig _config({
  double tiltFullScaleG = 0.5,
  double tiltDeadZone = 0.05,
  int tiltFilterTimeConstantMs = 80,
  double pushThresholdG = 1.2,
  int pushCooldownMs = 250,
}) => InputConfig(
  tiltFullScaleG: tiltFullScaleG,
  tiltDeadZone: tiltDeadZone,
  tiltFilterTimeConstantMs: tiltFilterTimeConstantMs,
  pushThresholdG: pushThresholdG,
  pushCooldownMs: pushCooldownMs,
  virtualTiltRampPerSec: 6,
  gyroSampleTimeoutMs: 1000,
  bleTiltAxis: ImuAxis.x,
  bleTiltInverted: false,
);

/// Rest = gravity on the z axis (`az = 1 g`).
ImuSample _s(
  int t, {
  double ax = 0,
  double ay = 0,
  double az = 1,
  double gx = 0,
  int seq = 0,
}) => ImuSample(timestampMs: t, seqNum: seq, ax: ax, ay: ay, az: az, gx: gx);

/// Samples every [_frameMs] from [fromMs] to [toMs] (exclusive) with given `az`.
List<ImuSample> _span(int fromMs, int toMs, {double az = 1, double ax = 0}) => [
  for (var t = fromMs; t < toMs; t += _frameMs) _s(t, az: az, ax: ax),
];

List<ControllerFrame> _feed(ImuGestureDetector d, List<ImuSample> samples) => [
  for (final s in samples) d.process(s)!,
];

int _pushCount(List<ControllerFrame> frames) =>
    frames.where((f) => f.isPushTriggered).length;

/// Impulse 2 g above rest — well over the 1.2 g threshold.
const _impulseAz = 3.0;

void main() {
  group('push', () {
    test('resting noise (±0.3 g per axis, 5 s) never triggers Push', () {
      final random = math.Random(7);
      double noise() => (random.nextDouble() * 2 - 1) * 0.3;
      final d = ImuGestureDetector(_config());

      final frames = _feed(d, [
        for (var t = 0; t < 5000; t += _frameMs)
          _s(t, ax: noise(), ay: noise(), az: 1 + noise()),
      ]);

      expect(_pushCount(frames), 0);
    });

    test('one impulse lasting 5 samples → exactly one Push, on its start', () {
      final d = ImuGestureDetector(_config());

      final frames = _feed(d, [
        ..._span(0, 100),
        ..._span(100, 200, az: _impulseAz),
        ..._span(200, 400),
      ]);

      expect(_pushCount(frames), 1);
      expect(frames.firstWhere((f) => f.isPushTriggered).timestampMs, 100);
    });

    test('second impulse inside cooldown is ignored', () {
      final d = ImuGestureDetector(_config());

      final frames = _feed(d, [
        ..._span(0, 100),
        ..._span(100, 140, az: _impulseAz),
        ..._span(140, 200),
        ..._span(200, 240, az: _impulseAz), // 100 ms after Push < 250 ms
        ..._span(240, 600),
      ]);

      expect(_pushCount(frames), 1);
    });

    test('second impulse after cooldown → second Push', () {
      final d = ImuGestureDetector(_config());

      final frames = _feed(d, [
        ..._span(0, 100),
        ..._span(100, 140, az: _impulseAz),
        ..._span(140, 360),
        ..._span(360, 400, az: _impulseAz), // 260 ms after Push
        ..._span(400, 500),
      ]);

      expect(_pushCount(frames), 2);
    });

    test('cooldown boundary: impulse exactly cooldown after Push fires', () {
      // Push at t=100, cooldown 250 ms → boundary at t=350.
      List<ControllerFrame> run(int impulseAt) {
        final d = ImuGestureDetector(_config());
        return _feed(d, [
          ..._span(0, 100),
          _s(100, az: _impulseAz),
          ..._span(120, 341),
          _s(impulseAt, az: _impulseAz),
        ]);
      }

      expect(_pushCount(run(349)), 1);
      expect(_pushCount(run(350)), 2);
    });

    test('impulse started in cooldown and outlasting it does not fire', () {
      final d = ImuGestureDetector(_config());

      final frames = _feed(d, [
        ..._span(0, 100),
        ..._span(100, 140, az: _impulseAz),
        ..._span(140, 200),
        ..._span(200, 600, az: _impulseAz), // lasts well past cooldown end
        ..._span(600, 700),
      ]);

      expect(_pushCount(frames), 1);
    });

    test('deviation exactly at threshold does not fire; just above does', () {
      final atThreshold = ImuGestureDetector(_config(pushThresholdG: 1.5));
      final above = ImuGestureDetector(_config(pushThresholdG: 1.5));

      final atFrames = _feed(atThreshold, [..._span(0, 60), _s(60, az: 2.5)]);
      final aboveFrames = _feed(above, [..._span(0, 60), _s(60, az: 2.501)]);

      expect(_pushCount(atFrames), 0);
      expect(_pushCount(aboveFrames), 1);
    });

    test('drop below gravity (yank / free fall) also counts as impulse', () {
      final d = ImuGestureDetector(_config(pushThresholdG: 0.5));

      final frames = _feed(d, [..._span(0, 60), _s(60, az: 0.25)]);

      expect(_pushCount(frames), 1);
    });

    test('first samples already above threshold do not fire until rest', () {
      final d = ImuGestureDetector(_config());

      final frames = _feed(d, [
        ..._span(0, 200, az: _impulseAz), // controller moving on connect
        ..._span(200, 260),
        ..._span(260, 300, az: _impulseAz),
      ]);

      expect(_pushCount(frames), 1);
      expect(frames.firstWhere((f) => f.isPushTriggered).timestampMs, 260);
    });
  });

  group('tilt', () {
    test('stays in [-1, 1] for extreme accelerations', () {
      final d = ImuGestureDetector(_config(tiltFilterTimeConstantMs: 0));

      expect(d.process(_s(0, ax: 5))!.tiltX, 1.0);
      expect(d.process(_s(20, ax: -5))!.tiltX, -1.0);
    });

    test('full scale maps to ±1, dead zone to 0, output continuous', () {
      final d = ImuGestureDetector(_config(tiltFilterTimeConstantMs: 0));
      double tiltAt(double ax) => d.process(_s(0, ax: ax))!.tiltX;

      expect(tiltAt(0.5), 1.0);
      expect(tiltAt(-0.5), -1.0);
      expect(tiltAt(0.02), 0.0); // 0.04 of scale < 0.05 dead zone
      expect(tiltAt(-0.025), 0.0); // exactly on the zone edge
      expect(tiltAt(0.026), closeTo(0, 0.01)); // no jump past the edge
      expect(tiltAt(0.25), closeTo((0.5 - 0.05) / 0.95, 1e-9));
    });

    test(
      'step input: monotonic rise, ≥ 99% of target after 5τ, no overshoot',
      () {
        final d = ImuGestureDetector(_config()); // τ = 80 ms
        d.process(_s(0));

        final frames = _feed(d, _span(_frameMs, 400 + _frameMs, ax: 0.5));
        final tilts = frames.map((f) => f.tiltX).toList();

        for (var i = 1; i < tilts.length; i++) {
          expect(tilts[i], greaterThan(tilts[i - 1]));
        }
        expect(tilts.first, lessThan(0.5)); // filter actually smooths
        expect(tilts.last, greaterThanOrEqualTo(0.99));
        expect(tilts.last, lessThanOrEqualTo(1.0));
      },
    );

    test('τ = 0 disables the filter', () {
      final d = ImuGestureDetector(_config(tiltFilterTimeConstantMs: 0));
      d.process(_s(0));

      expect(d.process(_s(20, ax: 0.5))!.tiltX, 1.0);
    });

    test('first sample initialises the filter (no ramp from 0)', () {
      final d = ImuGestureDetector(_config());

      expect(d.process(_s(1000, ax: 0.5))!.tiltX, 1.0);
    });

    test('duplicate timestamp (dt = 0) leaves tilt unchanged', () {
      final d = ImuGestureDetector(_config());
      d.process(_s(0));

      final before = d.process(_s(20, ax: 0.5))!.tiltX;
      final after = d.process(_s(20, ax: 0.5))!.tiltX;

      expect(after, before);
    });

    test('dt spike (2 s gap after lost frames) jumps straight to target', () {
      final d = ImuGestureDetector(_config());
      d.process(_s(0));

      expect(d.process(_s(2000, ax: 0.5))!.tiltX, closeTo(1.0, 1e-6));
    });
  });

  group('robustness', () {
    test('timestamp going backwards: no throw, cooldown keeps running', () {
      final d = ImuGestureDetector(_config());
      final before = _feed(d, [
        ..._span(99900, 100000),
        ..._span(100000, 100040, az: _impulseAz),
      ]);

      // Device clock reset (firmware restart / uint32 wrap).
      final after = _feed(d, [
        ..._span(0, 300),
        ..._span(300, 340, az: _impulseAz),
      ]);

      expect(_pushCount(before), 1);
      expect(_pushCount(after), 1);
      expect(after.every((f) => f.tiltX.isFinite), isTrue);
    });

    for (final bad in [double.nan, double.infinity, double.negativeInfinity]) {
      test('sample with $bad is dropped and does not poison state', () {
        final d = ImuGestureDetector(_config(tiltFilterTimeConstantMs: 0));
        d.process(_s(0, ax: 0.25));

        expect(d.process(_s(20, ax: bad)), isNull);
        expect(d.process(_s(40, az: bad)), isNull);
        final next = d.process(_s(60, ax: 0.25))!;

        expect(next.tiltX, closeTo((0.5 - 0.05) / 0.95, 1e-9));
        expect(next.isPushTriggered, isFalse);
      });
    }

    test('NaN sample mid-impulse does not re-arm → no second Push', () {
      final d = ImuGestureDetector(_config());

      final frames = [
        ..._feed(d, [..._span(0, 100), ..._span(100, 400, az: _impulseAz)]),
        ?d.process(_s(400, az: double.nan)),
        ..._feed(d, _span(420, 500, az: _impulseAz)), // same impulse continues
      ];

      expect(_pushCount(frames), 1);
    });

    test('uint32 timestamp wrap (0xFFFFFFF0 → 5) keeps detector working', () {
      final d = ImuGestureDetector(_config(tiltFilterTimeConstantMs: 0));
      const beforeWrap = 0xFFFFFFF0;

      final frames = _feed(d, [
        _s(beforeWrap - 40),
        _s(beforeWrap - 20),
        _s(beforeWrap, az: _impulseAz),
        _s(5), // counter wrap
        ..._span(25, 300),
        _s(300, az: _impulseAz),
        _s(320, ax: 0.5),
      ]);

      expect(_pushCount(frames), 2);
      expect(frames.last.tiltX, 1.0);
    });

    test('reset(): next sample initialises filter and requires re-arming', () {
      final d = ImuGestureDetector(_config());
      _feed(d, [..._span(0, 100), _s(100, az: _impulseAz), _s(120, ax: -0.5)]);

      d.reset();
      final first = d.process(_s(50, ax: 0.5, az: _impulseAz))!; // reconnect

      expect(first.tiltX, 1.0); // no ramp from the old tilt
      expect(first.isPushTriggered, isFalse); // no phantom Push
      expect(d.process(_s(70))!.isPushTriggered, isFalse);
      expect(d.process(_s(90, az: _impulseAz))!.isPushTriggered, isTrue);
    });

    test('reset() clears cooldown', () {
      final d = ImuGestureDetector(_config());
      _feed(d, [..._span(0, 100), _s(100, az: _impulseAz)]);

      d.reset();
      final frames = _feed(d, [_s(120), _s(140, az: _impulseAz)]);

      expect(_pushCount(frames), 1); // 40 ms after Push, still fires
    });

    test('frame carries raw sample fields unchanged', () {
      final d = ImuGestureDetector(_config());

      final frame = d.process(
        const ImuSample(
          timestampMs: 1234,
          seqNum: 65535,
          ax: 0.1,
          ay: -0.2,
          az: 0.97,
          gx: 1.5,
        ),
      )!;

      expect(frame.timestampMs, 1234);
      expect(frame.seqNum, 65535);
      expect((frame.ax, frame.ay, frame.az, frame.gx), (0.1, -0.2, 0.97, 1.5));
    });
  });
}
