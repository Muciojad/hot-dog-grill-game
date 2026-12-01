import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import '../../core/simulation/run_session.dart';

/// Debug readout of the run (F3): round, state, doneness against the golden
/// window, order time left, heat under the sausage and the flare phase.
final class RunDebugTextComponent extends TextComponent {
  RunDebugTextComponent(this._session, {super.position})
    : super(
        textRenderer: TextPaint(
          style: const TextStyle(
            color: Color(0xFFFFFFFF),
            fontSize: 14,
            fontFamily: 'monospace',
          ),
        ),
      );

  final RunSession _session;

  @override
  void update(double dt) {
    final s = _session;
    final p = s.params;
    text =
        'round ${s.round}  ${s.roundState.runtimeType}\n'
        'doneness ${_f(s.doneness)}  window [${_f(p.targetMin)}, ${_f(p.targetMax)}]\n'
        'time ${_f(s.remainingSec)} s  heat ${_f(s.sausageHeat)}\n'
        'flare ${s.flarePhase}';
  }

  static String _f(double v) => v.toStringAsFixed(2);
}
