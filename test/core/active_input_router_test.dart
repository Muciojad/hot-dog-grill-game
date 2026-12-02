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
  bleTiltAxis: ImuAxis.x,
  bleTiltInverted: false,
);

final class _FakeSource implements ControllerInputSource {
  _FakeSource({bool sync = true})
    : _frames = StreamController<ControllerFrame>.broadcast(sync: sync);

  final StreamController<ControllerFrame> _frames;

  void emitError() => _frames.addError(StateError('sensor failure'));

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

  final List<ControllerFeedbackState> sentFeedback = [];

  @override
  Future<void> sendHapticOrLedState(ControllerFeedbackState state) async =>
      sentFeedback.add(state);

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

  group('take', () {
    test('returns the active source state and consumes Push', () {
      final r = router(_selector());

      keyboard.emit(tilt: 0.5, push: true);

      expect(r.take(), const InputSnapshot(tilt: 0.5, push: true));
      expect(r.take(), const InputSnapshot(tilt: 0.5, push: false));
    });

    test('BLE Push latched before disconnect does not fire on fallback', () {
      final selector = _selector()..onBleConnected();
      final r = router(selector);

      ble.emit(tilt: 0.9, push: true);
      selector.onBleDisconnected();

      expect(r.take(), InputSnapshot.neutral);
    });

    test('stale gyro state is dropped after watchdog fallback', () {
      final selector = _selector(mobileWithGyro: true);
      final r = router(selector);

      gyro.emit(tilt: -0.8, push: true);
      selector.advance(_timeoutMs / 1000 + 0.01);

      expect(r.take(), InputSnapshot.neutral);
    });

    test('BLE → fallback → BLE again delivers Push of the new session', () {
      final selector = _selector()..onBleConnected();
      final r = router(selector);

      ble.emit(tilt: 0.9, push: true);
      selector.onBleDisconnected();
      keyboard.emit(tilt: -0.3);
      expect(r.take(), const InputSnapshot(tilt: -0.3, push: false));

      selector.onBleConnected();
      ble.emit(tilt: 0.6, push: true);

      expect(r.take(), const InputSnapshot(tilt: 0.6, push: true));
    });

    test('first frame of a new source replaces the old source state', () {
      final selector = _selector()..onBleConnected();
      final r = router(selector);

      ble.emit(tilt: 0.9, push: true);
      selector.onBleDisconnected();
      keyboard.emit(tilt: -0.1);

      expect(r.take(), const InputSnapshot(tilt: -0.1, push: false));
    });
  });

  test('gyro frame after watchdog fallback does not revert to gyro', () {
    final selector = _selector(mobileWithGyro: true);
    final r = router(selector);

    selector.advance(_timeoutMs / 1000 + 0.01);
    gyro.emit(tilt: 0.7, push: true);

    expect(selector.active, InputKind.virtual);
    expect(r.take(), InputSnapshot.neutral);
  });

  test('source stream error is contained and routing continues', () {
    final r = router(_selector());

    keyboard
      ..emitError()
      ..emit(tilt: 0.2);

    expect(r.take(), const InputSnapshot(tilt: 0.2, push: false));
  });

  test('asynchronously delivered frames are routed', () async {
    final asyncKeyboard = _FakeSource(sync: false);
    final r = ActiveInputRouter(
      selector: _selector(),
      latch: latch,
      sources: {InputKind.virtual: asyncKeyboard},
    );

    asyncKeyboard.emit(tilt: 0.4, push: true);
    expect(r.take(), InputSnapshot.neutral);
    await Future<void>.delayed(Duration.zero);

    expect(r.take(), const InputSnapshot(tilt: 0.4, push: true));
  });

  test('dispose cancels subscriptions and is idempotent', () async {
    final r = router(_selector());

    await r.dispose();
    await r.dispose();
    keyboard.emit(tilt: 1, push: true);

    expect(keyboard.hasListener, isFalse);
    expect(latch.take(), InputSnapshot.neutral);
  });

  group('sendFeedback', () {
    const state = ControllerFeedbackState.sweetSpot;

    test('reaches only the active source', () async {
      await router(_selector()..onBleConnected()).sendFeedback(state);

      expect(ble.sentFeedback, [state]);
      expect(keyboard.sentFeedback, isEmpty);
      expect(gyro.sentFeedback, isEmpty);
    });

    test('follows the selector after a BLE disconnect', () async {
      final selector = _selector()..onBleConnected();
      final r = router(selector);
      selector.onBleDisconnected();

      await r.sendFeedback(state);

      expect(ble.sentFeedback, isEmpty);
      expect(r.activeInput, InputKind.virtual);
      expect(keyboard.sentFeedback, [state]);
    });

    test('missing active source completes without throwing', () async {
      final selector = _selector()..onBleConnected();
      final r = ActiveInputRouter(
        selector: selector,
        latch: latch,
        sources: {InputKind.virtual: keyboard},
      );

      await expectLater(r.sendFeedback(state), completes);
      expect(keyboard.sentFeedback, isEmpty);
    });

    test('is ignored after dispose', () async {
      final r = router(_selector());
      await r.dispose();

      await r.sendFeedback(state);

      expect(keyboard.sentFeedback, isEmpty);
    });
  });
}
