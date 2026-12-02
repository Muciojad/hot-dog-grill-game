import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/input/virtual_input_sink.dart';
import 'package:hot_dog_grill/core/input/virtual_tilt_mixer.dart';

final class _RecordingSink implements VirtualInputSink {
  final List<Object> calls = [];

  Object? get last => calls.isEmpty ? null : calls.last;

  @override
  void setTiltTarget(double target) => calls.add(target);

  @override
  void releaseTilt() => calls.add('release');

  @override
  void pressPush() => calls.add('push');
}

void main() {
  late _RecordingSink output;
  late VirtualInputSink keyboard;
  late VirtualInputSink touch;

  setUp(() {
    output = _RecordingSink();
    final mixer = VirtualTiltMixer(output);
    keyboard = mixer.channel();
    touch = mixer.channel();
  });

  test('releasing touch keeps the tilt of a held key', () {
    keyboard.setTiltTarget(-1);
    touch.setTiltTarget(1);
    touch.releaseTilt();

    expect(output.last, -1.0);
  });

  test('both controls in the same direction stay within full tilt', () {
    keyboard.setTiltTarget(1);
    touch.setTiltTarget(1);

    expect(output.last, 1.0);
  });

  test('opposite controls cancel out while both are held', () {
    keyboard.setTiltTarget(1);
    touch.setTiltTarget(-1);

    expect(output.last, 0.0);
  });

  test('tilt is released only when every control is released', () {
    keyboard.setTiltTarget(1);
    touch.setTiltTarget(1);
    keyboard.releaseTilt();
    expect(output.last, 1.0);

    touch.releaseTilt();
    expect(output.last, 'release');
  });

  test(
    'non-finite targets count as neutral, out-of-range ones are clamped',
    () {
      keyboard.setTiltTarget(double.nan);
      expect(output.last, 0.0);

      keyboard.setTiltTarget(5);
      touch.setTiltTarget(double.negativeInfinity);
      expect(output.last, 1.0);
    },
  );

  test('one release frees a control however often it was pressed', () {
    touch
      ..setTiltTarget(1)
      ..setTiltTarget(1)
      ..releaseTilt();

    expect(output.last, 'release');
  });

  test('a control held at neutral keeps the tilt held, not released', () {
    keyboard.setTiltTarget(0);
    touch
      ..setTiltTarget(1)
      ..releaseTilt();

    expect(output.last, 0.0);
  });

  test('Push from any control reaches the output once', () {
    touch.pressPush();
    keyboard.pressPush();

    expect(output.calls, ['push', 'push']);
  });
}
