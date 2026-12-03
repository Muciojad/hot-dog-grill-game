import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/input/controller_input_source.dart';
import 'package:hot_dog_grill/core/simulation/run_input_gate.dart';
import 'package:hot_dog_grill/core/simulation/run_observer.dart';

final class _Host implements RunHost {
  _Host({required this.isRunning});

  @override
  final bool isRunning;

  int confirms = 0;

  @override
  void onConfirmKey() => confirms++;
}

void main() {
  const pushAndTilt = InputSnapshot(tilt: -0.7, push: true);

  test('a running run gets the snapshot unchanged, Push included', () {
    expect(
      RunInputGate.admit(_Host(isRunning: true), pushAndTilt),
      pushAndTilt,
    );
  });

  test('outside the run Push and tilt are dropped, not sent to the host', () {
    final host = _Host(isRunning: false);

    expect(RunInputGate.admit(host, pushAndTilt), isNull);
    expect(host.confirms, 0, reason: 'Push must never act as a confirm');
  });
}
