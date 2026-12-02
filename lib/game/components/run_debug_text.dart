import '../../core/simulation/run_session.dart';

/// Debug readout of the run (F3): round, state, doneness against the golden
/// window, order time left, heat under the sausage and the flare phase.
String runDebugText(RunSession s) {
  final p = s.params;
  return 'round ${s.round}  ${s.roundState.runtimeType}\n'
      'doneness ${_f(s.doneness)}  window [${_f(p.targetMin)}, ${_f(p.targetMax)}]\n'
      'time ${_f(s.remainingSec)} s  heat ${_f(s.sausageHeat)}\n'
      'flare ${s.flarePhase}';
}

String _f(double v) => v.toStringAsFixed(2);
