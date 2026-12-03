import '../difficulty/round_params.dart';
import '../state/round_state.dart';
import 'game_event.dart';

/// Read-only view of the current run, for whoever only displays it.
abstract interface class RunReadout {
  RoundState get roundState;

  /// 1-based number of the current sausage.
  int get round;
  int get streak;
  double get doneness;
  RoundParams get params;
  double get remainingSec;

  /// Heat the sausage cooked at in the latest tick.
  double get sausageHeat;
}

/// Gets the run state and events after every `RunSession.tick`.
abstract interface class RunObserver {
  void onRunTick(RunReadout run, List<GameEvent> events);
}

/// Decides whether the game loop advances the run (screen flow, §2.6).
abstract interface class RunHost {
  bool get isRunning;

  /// The confirm key (Enter) was pressed: PLAY in the menu, retry on the
  /// summary. Push is not a confirm — it only reaches a running run.
  void onConfirmKey();
}
