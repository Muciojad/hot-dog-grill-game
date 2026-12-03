import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/config/game_config.dart';
import 'package:hot_dog_grill/core/input/input_source_selector.dart';

const _timeoutMs = 1000;
const _timeoutSec = _timeoutMs / 1000;

const _config = InputConfig(
  tiltFullScaleG: 0.5,
  tiltDeadZone: 0.05,
  tiltFilterTimeConstantMs: 80,
  pushThresholdG: 1.2,
  pushCooldownMs: 250,
  virtualTiltRampPerSec: 6,
  gyroSampleTimeoutMs: _timeoutMs,
  bleTiltAxis: ImuAxis.x,
  bleTiltInverted: false,
);

InputSourceSelector _selector({
  bool hasGyro = true,
  bool isMobile = true,
  bool bleAvailable = true,
}) => InputSourceSelector(
  InputCapabilities(
    hasGyro: hasGyro,
    isMobile: isMobile,
    bleAvailable: bleAvailable,
  ),
  _config,
);

void main() {
  group('initial choice', () {
    final cases = [
      (hasGyro: true, isMobile: true, expected: InputKind.phoneGyro),
      (hasGyro: false, isMobile: true, expected: InputKind.virtual),
      (hasGyro: true, isMobile: false, expected: InputKind.virtual),
      (hasGyro: false, isMobile: false, expected: InputKind.virtual),
    ];
    for (final c in cases) {
      test(
        'hasGyro: ${c.hasGyro}, isMobile: ${c.isMobile} → ${c.expected}',
        () {
          expect(
            _selector(hasGyro: c.hasGyro, isMobile: c.isMobile).active,
            c.expected,
          );
        },
      );
    }
  });

  group('BLE', () {
    for (final (hasGyro, isMobile) in [
      (true, true),
      (false, true),
      (true, false),
    ]) {
      test(
        'connected overrides default (hasGyro: $hasGyro, isMobile: $isMobile), '
        'disconnect restores it',
        () {
          final s = _selector(hasGyro: hasGyro, isMobile: isMobile);
          final initial = s.active;

          s.onBleConnected();
          expect(s.active, InputKind.bleController);

          s.onBleDisconnected();
          expect(s.active, initial);
        },
      );
    }

    test('connect is ignored when platform has no BLE', () {
      final s = _selector(bleAvailable: false)..onBleConnected();
      expect(s.active, InputKind.phoneGyro);
    });

    test('repeated connect/disconnect is idempotent', () {
      final s = _selector()
        ..onBleConnected()
        ..onBleConnected();
      expect(s.active, InputKind.bleController);

      s
        ..onBleDisconnected()
        ..onBleDisconnected();
      expect(s.active, InputKind.phoneGyro);
    });

    test('disconnect without connect is a no-op', () {
      final s = _selector()..onBleDisconnected();
      expect(s.active, InputKind.phoneGyro);
    });

    test(
      'canOfferBle follows platform availability, regardless of active source',
      () {
        expect(_selector(bleAvailable: false).canOfferBle, isFalse);
        final s = _selector();
        expect(s.canOfferBle, isTrue);
        s.onBleConnected();
        expect(s.canOfferBle, isTrue);
      },
    );
  });

  group('lock (leaving the start menu)', () {
    test('hides the BLE option', () {
      final s = _selector()..lock();
      expect(s.canOfferBle, isFalse);
    });

    test('connect after lock is ignored — no switching mid-game', () {
      final s = _selector()
        ..lock()
        ..onBleConnected();
      expect(s.active, InputKind.phoneGyro);
    });

    test('hides the BLE option also when BLE is already connected', () {
      final s = _selector()
        ..onBleConnected()
        ..lock();
      expect(s.canOfferBle, isFalse);
    });

    test('BLE chosen in menu stays after lock', () {
      final s = _selector()
        ..onBleConnected()
        ..lock();
      expect(s.active, InputKind.bleController);
    });

    test('disconnect after lock still forces fallback to default', () {
      final s = _selector()
        ..onBleConnected()
        ..lock()
        ..onBleDisconnected();
      expect(s.active, InputKind.phoneGyro);
    });

    test('gyro silence after lock still forces fallback to virtual', () {
      final s = _selector()
        ..lock()
        ..advance(_timeoutSec + 0.01);
      expect(s.active, InputKind.virtual);
    });
  });

  group('gyro watchdog', () {
    test('silence of exactly the timeout keeps gyro', () {
      final s = _selector()
        ..advance(_timeoutSec / 2)
        ..advance(_timeoutSec / 2);
      expect(s.active, InputKind.phoneGyro);
    });

    test('silence just over the timeout falls back to virtual', () {
      final s = _selector()
        ..advance(_timeoutSec)
        ..advance(0.001);
      expect(s.active, InputKind.virtual);
    });

    test('a single dt spike longer than the timeout falls back at once', () {
      final s = _selector()..advance(_timeoutSec * 5);
      expect(s.active, InputKind.virtual);
    });

    test('regular samples keep gyro indefinitely', () {
      final s = _selector();
      for (var i = 0; i < 100; i++) {
        s
          ..advance(_timeoutSec * 0.9)
          ..onPhoneSensorFrame();
      }
      expect(s.active, InputKind.phoneGyro);
    });

    test('fallback is sticky — late samples do not bring gyro back', () {
      final s = _selector()
        ..advance(_timeoutSec * 2)
        ..onPhoneSensorFrame()
        ..advance(0.02);
      expect(s.active, InputKind.virtual);
    });

    for (final dt in [0.0, -1.0, double.nan, double.infinity]) {
      test('advance($dt) is a no-op', () {
        final s = _selector()
          ..advance(_timeoutSec)
          ..advance(dt);
        expect(s.active, InputKind.phoneGyro);
      });
    }

    test('time with BLE connected does not count as gyro silence', () {
      final s = _selector()
        ..onBleConnected()
        ..advance(_timeoutSec * 10)
        ..onBleDisconnected();
      expect(s.active, InputKind.phoneGyro);
    });

    test('after disconnect the timeout window starts fresh', () {
      final s = _selector()
        ..advance(_timeoutSec * 0.9)
        ..onBleConnected()
        ..onBleDisconnected()
        ..advance(_timeoutSec * 0.9);
      expect(s.active, InputKind.phoneGyro);

      s.advance(_timeoutSec * 0.2);
      expect(s.active, InputKind.virtual);
    });

    test('disconnect after gyro was lost returns to virtual', () {
      final s = _selector()
        ..advance(_timeoutSec * 2)
        ..onBleConnected()
        ..onBleDisconnected();
      expect(s.active, InputKind.virtual);
    });
  });
}
