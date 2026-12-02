import '../../config/game_config.dart';
import '../input/controller_input_source.dart';
import '../simulation/run_observer.dart';
import '../state/app_state.dart';
import '../state/round_state.dart';

/// Decides what the controller shows (§3 LED: idle / cooking / sweet spot /
/// danger). The golden window wins over danger: it is the moment to Push.
final class FeedbackPolicy {
  const FeedbackPolicy({
    required this.dangerHeat,
    required this.dangerTimeLeftSec,
  });

  factory FeedbackPolicy.fromGameConfig(GameConfig config) => FeedbackPolicy(
    dangerHeat: config.heat.baseHeat * config.feedback.dangerHeatRatio,
    dangerTimeLeftSec: config.feedback.dangerTimeLeftSec,
  );

  /// Absolute heat under the sausage from which it counts as danger.
  final double dangerHeat;
  final double dangerTimeLeftSec;

  ControllerFeedbackState stateFor(AppState app, RunReadout run) =>
      switch (app) {
        StartMenu() || RunSummary() => ControllerFeedbackState.idle,
        RunEnding() => ControllerFeedbackState.dangerOrBurnt,
        Playing() => _playing(run),
      };

  ControllerFeedbackState _playing(RunReadout run) => switch (run.roundState) {
    Grilling() => _grilling(run),
    Spawning() || Packing() => ControllerFeedbackState.cooking,
    Failed() => ControllerFeedbackState.dangerOrBurnt,
  };

  ControllerFeedbackState _grilling(RunReadout run) {
    if (isInWindow(run)) return ControllerFeedbackState.sweetSpot;
    if (isOverheating(run) || isRunningOut(run)) {
      return ControllerFeedbackState.dangerOrBurnt;
    }
    return ControllerFeedbackState.cooking;
  }

  /// Bounds inclusive; NaN is never inside.
  bool isInWindow(RunReadout run) =>
      run.doneness >= run.params.targetMin &&
      run.doneness <= run.params.targetMax;

  bool isOverheating(RunReadout run) => run.sausageHeat >= dangerHeat;

  bool isRunningOut(RunReadout run) => run.remainingSec <= dangerTimeLeftSec;
}
