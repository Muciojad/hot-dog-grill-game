import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Smooth 0 → 1 → 0 glow over one period; [phase] wraps to `[0, 1)`.
double pulseGlow(double phase) => 0.5 - 0.5 * math.cos(2 * math.pi * phase);

/// Pulse period; non-positive or non-finite [hz] gives no period (`null`).
Duration? pulsePeriod(double hz) {
  if (!hz.isFinite || hz <= 0) return null;
  return Duration(microseconds: (Duration.microsecondsPerSecond / hz).round());
}

/// Rebuilds [builder] with a glow in `[0, 1]` while [active]; idle it stays
/// at `0` and costs no frames.
class Pulse extends StatefulWidget {
  const Pulse({
    required this.active,
    required this.hz,
    required this.builder,
    this.child,
    super.key,
  });

  final bool active;
  final double hz;
  final Widget Function(BuildContext context, double glow, Widget? child)
  builder;
  final Widget? child;

  @override
  State<Pulse> createState() => _PulseState();
}

class _PulseState extends State<Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(Pulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hz != widget.hz || oldWidget.active != widget.active) {
      _sync();
    }
  }

  void _sync() {
    final period = pulsePeriod(widget.hz);
    if (!widget.active || period == null) {
      _controller
        ..stop()
        ..value = 0;
      return;
    }
    _controller.duration = period;
    if (!_controller.isAnimating) unawaited(_controller.repeat());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) =>
        widget.builder(context, pulseGlow(_controller.value), child),
    child: widget.child,
  );
}
