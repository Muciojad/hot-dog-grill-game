import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/config/game_config.dart';
import 'package:hot_dog_grill/core/input/active_input_router.dart';
import 'package:hot_dog_grill/core/input/controller_input_source.dart';
import 'package:hot_dog_grill/core/input/input_latch.dart';
import 'package:hot_dog_grill/core/input/input_source_selector.dart';

const _timeoutMs = 1000;

const _config = InputConfig(
  tiltFullScaleG: 0.5,
  tiltDeadZone: 0.05,
  tiltFilterTimeConstantMs: 80,
  pushThresholdG: 1.2,
  pushCooldownMs: 250,
  virtualTiltRampPerSec: 6,
  gyroSampleTimeoutMs: _timeoutMs,
  bleStaleResyncCount: 25,
);

final class _FakeSource implements ControllerInputSource {
  final StreamController<ControllerFrame> _frames =
      StreamController<ControllerFrame>.broadcast(sync: true);

  void emit({double tilt = 0, bool push = false}) => _frames.add(
    ControllerFrame(
      timestampMs: 0,
      seqNum: 0,
      ax: 0,
      ay: 0,
      az: 1,
      gx: 0,
      tiltX: tilt,
      isPushTriggered: push,
    ),
  );

  bool get hasListener => _frames.hasListener;

  @override
  Stream<ControllerFrame> get frames => _frames.stream;

  @override
  Future<void> sendHapticOrLedState(ControllerFeedbackState state) async {}

  @override
  Future<void> dispose() => _frames.close();
}

InputSourceSelector _selector({bool mobileWithGyro = false}) =>
    InputSourceSelector(
      InputCapabilities(
        hasGyro: mobileWithGyro,
        isMobile: mobileWithGyro,
        bleAvailable: true,
      ),
      _config,
    );

void main() {
  late _FakeSource keyboard;
  late _FakeSource gyro;
  late _FakeSource ble;
  late InputLatch latch;

  setUp(() {
    keyboard = _FakeSource();
    gyro = _FakeSource();
    ble = _FakeSource();
    latch = InputLatch();
  });

  ActiveInputRouter router(InputSourceSelector selector) => ActiveInputRouter(
    selector: selector,
    latch: latch,
    sources: {
      InputKind.virtual: keyboard,
      InputKind.phoneGyro: gyro,
      InputKind.bleController: ble,
    },
  );

  test('frame from the active source reaches the latch', () {
    router(_selector());

    keyboard.emit(tilt: 0.4, push: true);

    expect(latch.take(), const InputSnapshot(tilt: 0.4, push: true));
  });

  test('frames from inactive sources are dropped, Push included', () {
    router(_selector());

    gyro.emit(tilt: -0.7, push: true);
    ble.emit(tilt: 0.9, push: true);

    expect(latch.take(), InputSnapshot.neutral);
  });

  test('gyro frame feeds the watchdog even while gyro is inactive', () {
    final selector = _selector(mobileWithGyro: true)..onBleConnected();
    router(selector);

    selector.advance(0.9);
    gyro.emit();
    selector
      ..onBleDisconnected()
      ..advance(0.9);

    expect(selector.active, InputKind.phoneGyro);
  });

  test('gyro frames keep the gyro alive past the timeout', () {
    final selector = _selector(mobileWithGyro: true);
    router(selector);

    for (var i = 0; i < 4; i++) {
      selector.advance(0.6);
      gyro.emit();
    }

    expect(selector.active, InputKind.phoneGyro);
  });

  test('BLE connected → BLE frames routed, keyboard ignored', () {
    final selector = _selector()..onBleConnected();
    router(selector);

    keyboard.emit(tilt: -1, push: true);
    ble.emit(tilt: 0.5);

    expect(latch.take(), const InputSnapshot(tilt: 0.5, push: false));
  });

  test('BLE disconnected → fallback routed, later BLE frames ignored', () {
    final selector = _selector()..onBleConnected();
    router(selector);

    selector.onBleDisconnected();
    keyboard.emit(tilt: 0.3);
    ble.emit(tilt: 0.9, push: true);

    expect(latch.take(), const InputSnapshot(tilt: 0.3, push: false));
  });

  test('watchdog fallback to virtual reroutes without resubscribing', () {
    final selector = _selector(mobileWithGyro: true);
    router(selector);

    selector.advance(_timeoutMs / 1000 + 0.01);
    keyboard.emit(tilt: -0.2, push: true);

    expect(selector.active, InputKind.virtual);
    expect(latch.take(), const InputSnapshot(tilt: -0.2, push: true));
  });

  test('missing source for a kind does not throw', () {
    final selector = _selector()..onBleConnected();
    ActiveInputRouter(
      selector: selector,
      latch: latch,
      sources: {InputKind.virtual: keyboard},
    );

    keyboard.emit(tilt: 1);

    expect(latch.take(), InputSnapshot.neutral);
  });

  test('dispose cancels subscriptions and is idempotent', () async {
    final r = router(_selector());

    await r.dispose();
    await r.dispose();
    keyboard.emit(tilt: 1, push: true);

    expect(keyboard.hasListener, isFalse);
    expect(latch.take(), InputSnapshot.neutral);
  });
}
