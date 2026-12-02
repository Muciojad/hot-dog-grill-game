import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/input/virtual_input_sink.dart';
import 'package:hot_dog_grill/ui/touch_controls.dart';

final class _RecordingSink implements VirtualInputSink {
  final List<String> calls = [];

  @override
  void setTiltTarget(double target) => calls.add('tilt $target');

  @override
  void releaseTilt() => calls.add('release');

  @override
  void pressPush() => calls.add('push');
}

void main() {
  late _RecordingSink sink;
  late TouchControls controls;

  setUp(() {
    sink = _RecordingSink();
    controls = TouchControls(sink);
  });

  test('holding left tilts left, letting go eases back', () {
    controls
      ..holdLeft(true)
      ..holdLeft(false);
    expect(sink.calls, ['tilt -1.0', 'release']);
  });

  test('holding right tilts right', () {
    controls.holdRight(true);
    expect(sink.calls, ['tilt 1.0']);
  });

  test('both held cancel out, releasing one leaves the other', () {
    controls
      ..holdLeft(true)
      ..holdRight(true)
      ..holdLeft(false);
    expect(sink.calls, ['tilt -1.0', 'tilt 0.0', 'tilt 1.0']);
  });

  test('push is a one-shot press and does not touch the tilt', () {
    controls
      ..holdRight(true)
      ..push();
    expect(sink.calls, ['tilt 1.0', 'push']);
  });
}
