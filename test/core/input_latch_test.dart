import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/input/controller_input_source.dart';
import 'package:hot_dog_grill/core/input/input_latch.dart';

ControllerFrame _frame({double tilt = 0, bool push = false}) => ControllerFrame(
  timestampMs: 0,
  seqNum: 0,
  ax: 0,
  ay: 0,
  az: 1,
  gx: 0,
  tiltX: tilt,
  isPushTriggered: push,
);

void main() {
  test('no frames yet → neutral snapshot', () {
    expect(InputLatch().take(), InputSnapshot.neutral);
  });

  test('tilt comes from the latest frame', () {
    final latch = InputLatch()
      ..onFrame(_frame(tilt: -0.4))
      ..onFrame(_frame(tilt: 0.7));

    expect(latch.take().tilt, 0.7);
  });

  test('push between ticks is kept even if later frames have no push', () {
    final latch = InputLatch()
      ..onFrame(_frame(push: true))
      ..onFrame(_frame())
      ..onFrame(_frame());

    expect(latch.take().push, isTrue);
  });

  test('several pushes before one take → one push, consumed by take', () {
    final latch = InputLatch()
      ..onFrame(_frame(push: true))
      ..onFrame(_frame(push: true));

    expect(latch.take().push, isTrue);
    expect(latch.take().push, isFalse);
  });

  test('clear drops latched push and tilt', () {
    final latch = InputLatch()..onFrame(_frame(tilt: 0.6, push: true));

    latch.clear();

    expect(latch.take(), InputSnapshot.neutral);
  });

  test('tilt survives take (held until next frame)', () {
    final latch = InputLatch()..onFrame(_frame(tilt: 0.3));
    latch.take();

    expect(latch.take(), const InputSnapshot(tilt: 0.3, push: false));
  });
}
