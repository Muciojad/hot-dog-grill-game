import '../input/controller_input_source.dart';
import 'run_observer.dart';

/// Lets loop input reach the run only while it advances (§2.6).
///
/// Outside the run (menu, summary) the whole snapshot is dropped: Push never
/// starts or retries a run, so a gesture meant for the sausage cannot skip
/// the summary.
abstract final class RunInputGate {
  /// Input for `RunSession.tick`, or `null` when the run does not advance.
  static InputSnapshot? admit(RunHost host, InputSnapshot input) =>
      host.isRunning ? input : null;
}
