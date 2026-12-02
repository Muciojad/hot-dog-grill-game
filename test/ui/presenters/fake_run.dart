import 'package:hot_dog_grill/core/difficulty/round_params.dart';
import 'package:hot_dog_grill/core/simulation/run_observer.dart';
import 'package:hot_dog_grill/core/state/round_state.dart';

RoundParams roundParams({double targetMin = 0.7, double targetMax = 0.85}) =>
    RoundParams(
      targetMin: targetMin,
      targetMax: targetMax,
      timeLimitSec: 10,
      noiseSpeed: 1,
      linearDamping: 1,
      flare: const FlaresDisabled(),
    );

final class FakeRun implements RunReadout {
  FakeRun({
    this.roundState = const Grilling(),
    this.round = 1,
    this.streak = 0,
    this.doneness = 0,
    RoundParams? params,
    this.remainingSec = 10,
    this.sausageHeat = 1,
  }) : params = params ?? roundParams();

  @override
  RoundState roundState;
  @override
  int round;
  @override
  int streak;
  @override
  double doneness;
  @override
  RoundParams params;
  @override
  double remainingSec;
  @override
  double sausageHeat;
}
