import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show KeyEventResult;
import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/input/virtual_input_sink.dart';
import 'package:hot_dog_grill/game/keyboard_controls.dart';

final class _RecordingSink implements VirtualInputSink {
  final List<double> targets = [];
  int pushes = 0;

  @override
  void setTiltTarget(double target) => targets.add(target);

  @override
  void releaseTilt() => targets.add(0);

  @override
  void pressPush() => pushes++;
}

KeyDownEvent _down(LogicalKeyboardKey key) => KeyDownEvent(
  physicalKey: PhysicalKeyboardKey.keyA,
  logicalKey: key,
  timeStamp: Duration.zero,
);

KeyUpEvent _up(LogicalKeyboardKey key) => KeyUpEvent(
  physicalKey: PhysicalKeyboardKey.keyA,
  logicalKey: key,
  timeStamp: Duration.zero,
);

KeyRepeatEvent _repeat(LogicalKeyboardKey key) => KeyRepeatEvent(
  physicalKey: PhysicalKeyboardKey.keyA,
  logicalKey: key,
  timeStamp: Duration.zero,
);

void main() {
  late _RecordingSink sink;
  late KeyboardControls controls;

  setUp(() {
    sink = _RecordingSink();
    controls = KeyboardControls(sink);
  });

  test('right arrow → tilt +1, left arrow → tilt −1', () {
    const right = LogicalKeyboardKey.arrowRight;
    const left = LogicalKeyboardKey.arrowLeft;

    expect(controls.onKeyEvent(_down(right), {right}), KeyEventResult.handled);
    controls.onKeyEvent(_down(left), {left});

    expect(sink.targets, [1, -1]);
  });

  test('A and D work like the arrows', () {
    const a = LogicalKeyboardKey.keyA;
    const d = LogicalKeyboardKey.keyD;

    controls
      ..onKeyEvent(_down(d), {d})
      ..onKeyEvent(_down(a), {a});

    expect(sink.targets, [1, -1]);
  });

  test('left and right held together cancel out', () {
    const left = LogicalKeyboardKey.arrowLeft;
    const right = LogicalKeyboardKey.arrowRight;

    controls.onKeyEvent(_down(right), {left, right});

    expect(sink.targets.single, 0);
  });

  test('key-up recomputes tilt from the keys still held', () {
    const left = LogicalKeyboardKey.arrowLeft;
    const right = LogicalKeyboardKey.arrowRight;

    controls
      ..onKeyEvent(_up(right), {left})
      ..onKeyEvent(_up(left), {});

    expect(sink.targets, [-1, 0]);
  });

  test('space down presses Push once; auto-repeat and key-up do not', () {
    const space = LogicalKeyboardKey.space;

    controls
      ..onKeyEvent(_down(space), {space})
      ..onKeyEvent(_repeat(space), {space})
      ..onKeyEvent(_up(space), {});

    expect(sink.pushes, 1);
  });

  for (final key in [
    LogicalKeyboardKey.tab,
    LogicalKeyboardKey.f5,
    LogicalKeyboardKey.keyR,
  ]) {
    test('${key.keyLabel} is ignored and does not touch the sink', () {
      expect(controls.onKeyEvent(_down(key), {key}), KeyEventResult.ignored);
      expect(sink.targets, isEmpty);
      expect(sink.pushes, 0);
    });
  }

  for (final modifier in [
    LogicalKeyboardKey.controlLeft,
    LogicalKeyboardKey.metaLeft,
  ]) {
    test('${modifier.keyLabel} + D is left to the browser', () {
      const d = LogicalKeyboardKey.keyD;

      expect(
        controls.onKeyEvent(_down(d), {modifier, d}),
        KeyEventResult.ignored,
      );
      expect(sink.targets, isEmpty);
    });
  }

  test('syncHeld restores tilt from keys held when focus returns', () {
    controls.syncHeld({LogicalKeyboardKey.arrowRight});

    expect(sink.targets, [1]);
  });

  test('releaseAll zeroes tilt', () {
    controls.releaseAll();

    expect(sink.targets, [0]);
  });
}
