import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/config/game_config.dart';
import 'package:hot_dog_grill/core/input/controller_input_source.dart';
import 'package:hot_dog_grill/infrastructure/input/keyboard_touch_input.dart';

const _ramp = 6.0; // full tilt in ~167 ms
const _cooldownMs = 250;
const _frame = 0.02;

InputConfig _config({int pushCooldownMs = _cooldownMs}) => InputConfig(
  tiltFullScaleG: 0.5,
  tiltDeadZone: 0.05,
  tiltFilterTimeConstantMs: 80,
  pushThresholdG: 1.2,
  pushCooldownMs: pushCooldownMs,
  virtualTiltRampPerSec: _ramp,
  gyroSampleTimeoutMs: 1000,
  bleTiltAxis: ImuAxis.x,
  bleTiltInverted: false,
);

/// Collects frames; the broadcast stream delivers them asynchronously, so
/// each step ends by yielding to the event loop.
final class _Harness {
  _Harness([InputConfig? config])
    : input = KeyboardTouchInput(config ?? _config()) {
    input.frames.listen(frames.add);
  }

  final KeyboardTouchInput input;
  final List<ControllerFrame> frames = [];

  Future<ControllerFrame> step(double dtSec) async {
    final before = frames.length;
    input.advance(dtSec);
    await Future<void>.delayed(Duration.zero);
    expect(frames.length, before + 1, reason: 'advance($dtSec) → one frame');
    return frames.last;
  }

  Future<void> stepExpectingNoFrame(double dtSec) async {
    final before = frames.length;
    input.advance(dtSec);
    await Future<void>.delayed(Duration.zero);
    expect(frames.length, before, reason: 'advance($dtSec) → no frame');
  }
}

void main() {
  group('neutral frames', () {
    test('no input → tilt 0, no push, zeroed IMU fields', () async {
      final h = _Harness();
      final f = await h.step(_frame);
      expect(f.tiltX, 0);
      expect(f.isPushTriggered, isFalse);
      expect([f.ax, f.ay, f.az, f.gx], everyElement(0));
    });
  });

  group('tilt ramp', () {
    test(
      'approaches target at constant rate and stops exactly on it',
      () async {
        final h = _Harness()..input.setTiltTarget(1);
        expect((await h.step(0.1)).tiltX, closeTo(0.6, 1e-9));
        expect((await h.step(0.1)).tiltX, 1.0);
        expect((await h.step(0.1)).tiltX, 1.0);
      },
    );

    test('release returns smoothly to 0 without overshoot', () async {
      final h = _Harness()..input.setTiltTarget(1);
      await h.step(1);
      h.input.releaseTilt();
      expect((await h.step(0.1)).tiltX, closeTo(0.4, 1e-9));
      expect((await h.step(0.1)).tiltX, 0.0);
      expect((await h.step(0.1)).tiltX, 0.0);
    });

    test('direction flip passes through 0 at the same rate', () async {
      final h = _Harness()..input.setTiltTarget(1);
      await h.step(1);
      h.input.setTiltTarget(-1);
      expect((await h.step(1 / _ramp)).tiltX, closeTo(0, 1e-9));
      expect((await h.step(0.1)).tiltX, closeTo(-0.6, 1e-9));
    });

    test('partial target (drag) is reached, not full scale', () async {
      final h = _Harness()..input.setTiltTarget(0.3);
      expect((await h.step(0.5)).tiltX, closeTo(0.3, 1e-12));
    });

    for (final (target, expected) in [
      (5.0, 1.0),
      (-5.0, -1.0),
      (double.nan, 0.0),
      (double.infinity, 0.0),
      (double.negativeInfinity, 0.0),
    ]) {
      test('target $target is sanitised to $expected', () async {
        final h = _Harness()..input.setTiltTarget(target);
        final tilt = (await h.step(1)).tiltX;
        expect(tilt, expected);
        expect(tilt.isFinite, isTrue);
      });
    }

    test(
      'NaN target after full tilt returns to 0 instead of poisoning',
      () async {
        final h = _Harness()..input.setTiltTarget(1);
        await h.step(1);
        h.input.setTiltTarget(double.nan);
        expect((await h.step(1)).tiltX, 0.0);
      },
    );
  });

  group('push', () {
    test('true only in the next frame, then false', () async {
      final h = _Harness()..input.pressPush();
      expect((await h.step(_frame)).isPushTriggered, isTrue);
      expect((await h.step(_frame)).isPushTriggered, isFalse);
    });

    test(
      'two presses between frames → single push even without cooldown',
      () async {
        final h = _Harness(_config(pushCooldownMs: 0))
          ..input.pressPush()
          ..input.pressPush();
        expect((await h.step(_frame)).isPushTriggered, isTrue);
        expect((await h.step(_frame)).isPushTriggered, isFalse);
      },
    );

    test('press during cooldown is dropped, not buffered', () async {
      final h = _Harness()..input.pressPush();
      await h.step(0.1);
      h.input.pressPush(); // 100 ms after the previous one < 250 ms
      expect((await h.step(0.1)).isPushTriggered, isFalse);
      expect((await h.step(0.1)).isPushTriggered, isFalse);
    });

    test('press accepted exactly when cooldown elapses (boundary)', () async {
      final h = _Harness()..input.pressPush();
      await h.step(_frame); // frame with Push — cooldown starts
      await h.step(0.125);
      await h.step(0.125); // exactly 250 ms since the Push frame
      h.input.pressPush();
      expect((await h.step(_frame)).isPushTriggered, isTrue);
    });

    test('press 1 ms before cooldown end is dropped', () async {
      final h = _Harness()..input.pressPush();
      await h.step(0.249);
      h.input.pressPush();
      expect((await h.step(_frame)).isPushTriggered, isFalse);
    });

    test('spamming every frame never exceeds the cooldown cadence', () async {
      final h = _Harness();
      for (var i = 0; i < 100; i++) {
        h.input.pressPush();
        await h.step(_frame);
      }
      final pushTimes = [
        for (final f in h.frames)
          if (f.isPushTriggered) f.timestampMs,
      ];
      expect(pushTimes, isNotEmpty);
      for (var i = 1; i < pushTimes.length; i++) {
        expect(
          pushTimes[i] - pushTimes[i - 1],
          greaterThanOrEqualTo(_cooldownMs),
        );
      }
    });
  });

  group('push cadence under uneven dt', () {
    List<int> pushTimes(_Harness h) => [
      for (final f in h.frames)
        if (f.isPushTriggered) f.timestampMs,
    ];

    void expectCadence(List<int> times) {
      expect(times.length, greaterThan(1));
      for (var i = 1; i < times.length; i++) {
        expect(
          times[i] - times[i - 1],
          greaterThanOrEqualTo(_cooldownMs),
          reason: 'push at ${times[i - 1]} ms → ${times[i]} ms',
        );
      }
    }

    test('push in a 100 ms lag frame, then spam at 16 ms', () async {
      final h = _Harness()..input.pressPush();
      await h.step(0.1);
      for (var i = 0; i < 60; i++) {
        h.input.pressPush();
        await h.step(0.016);
      }
      expectCadence(pushTimes(h));
    });

    test('spam with irregular dt pattern keeps the cadence', () async {
      final h = _Harness();
      const pattern = [0.005, 0.05, 0.016, 0.033, 0.001];
      for (var i = 0; i < 200; i++) {
        h.input.pressPush();
        await h.step(pattern[i % pattern.length]);
      }
      expectCadence(pushTimes(h));
    });

    test(
      'cooldown counts from the emitted push frame, not the press',
      () async {
        final h = _Harness()..input.pressPush();
        await h.step(0.1); // press 100 ms before the Push frame
        await h.step(0.2); // 200 ms since the Push frame
        h.input.pressPush();
        expect((await h.step(_frame)).isPushTriggered, isFalse);
      },
    );

    test('non-binary dt sums reaching the cooldown re-enable push', () async {
      final h = _Harness()..input.pressPush();
      await h.step(_frame);
      for (var i = 0; i < 25; i++) {
        await h.step(0.01); // 25 × 10 ms ≈ 250 ms (with binary rounding error)
      }
      h.input.pressPush();
      final pushed = (await h.step(_frame)).isPushTriggered;
      // 0.01 * 1000 is exactly 10.0, so the sum lands on the boundary.
      expect(pushed, isTrue);
    });
  });

  group('time and sequencing', () {
    for (final dt in [0.0, -0.016, double.nan, double.infinity]) {
      test('advance($dt) → no frame and no state change', () async {
        final h = _Harness()
          ..input.setTiltTarget(1)
          ..input.pressPush();
        await h.stepExpectingNoFrame(dt);
        final f = await h.step(0.1);
        expect(f.tiltX, closeTo(0.6, 1e-9));
        expect(f.isPushTriggered, isTrue, reason: 'push kept for real frame');
        expect(f.timestampMs, 100);
      });
    }

    test('huge dt spike reaches target without overshoot', () async {
      final h = _Harness()..input.setTiltTarget(-0.7);
      expect((await h.step(30)).tiltX, closeTo(-0.7, 1e-12));
    });

    test('timestampMs accumulates game time monotonically', () async {
      final h = _Harness();
      final stamps = [
        for (final dt in [0.016, 0.017, 0.033, 0.001])
          (await h.step(dt)).timestampMs,
      ];
      expect(stamps, [16, 33, 66, 67]);
    });

    test('seqNum starts at 0 and wraps 65535 → 0', () async {
      final h = _Harness();
      for (var i = 0; i < 65536; i++) {
        h.input.advance(0.001);
      }
      await Future<void>.delayed(Duration.zero);
      expect(h.frames.first.seqNum, 0);
      expect(h.frames[65535].seqNum, 65535);
      expect((await h.step(0.001)).seqNum, 0);
    });
  });

  group('lifecycle', () {
    test('dispose closes the stream; later calls are no-ops', () async {
      final input = KeyboardTouchInput(_config());
      var done = false;
      final received = <ControllerFrame>[];
      input.frames.listen(received.add, onDone: () => done = true);
      await input.dispose();
      expect(done, isTrue);
      input
        ..setTiltTarget(1)
        ..pressPush()
        ..advance(_frame);
      await input.dispose(); // idempotent
      expect(received, isEmpty);
    });

    test('LED/haptic feedback is accepted and ignored', () async {
      final input = KeyboardTouchInput(_config());
      await expectLater(
        input.sendHapticOrLedState(ControllerFeedbackState.sweetSpot),
        completes,
      );
      await input.dispose();
    });
  });
}
