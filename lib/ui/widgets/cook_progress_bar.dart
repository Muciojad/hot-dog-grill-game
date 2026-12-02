import 'package:flutter/widgets.dart';

import '../art/ui_art.dart';
import '../text/ui_strings.dart';
import 'nine_slice_box.dart';
import 'pulse.dart';

/// Track fractions of the cook bar; the track shows 0–100 %, and a burnt
/// sausage (past `targetMax`) fills it.
final class CookBarGeometry {
  factory CookBarGeometry({
    required double doneness,
    required double targetMin,
    required double targetMax,
  }) {
    final start = _unit(targetMin);
    final burnt = doneness > targetMax;
    return CookBarGeometry._(
      fill: burnt ? 1 : _unit(doneness),
      burnt: burnt,
      windowStart: start,
      windowEnd: _unit(targetMax).clamp(start, 1),
      percent: doneness.isNaN ? 0 : (doneness * 100).clamp(0, 999).round(),
      windowLabel: UiStrings.cookWindow(
        _percent(targetMin),
        _percent(targetMax),
      ),
    );
  }

  const CookBarGeometry._({
    required this.fill,
    required this.burnt,
    required this.windowStart,
    required this.windowEnd,
    required this.percent,
    required this.windowLabel,
  });

  final double fill;

  /// Past the window: the fill turns red and spans the whole track.
  final bool burnt;
  final double windowStart;
  final double windowEnd;
  final int percent;
  final String windowLabel;

  static double _unit(double value) => value.isNaN ? 0 : value.clamp(0, 1);
  static int _percent(double value) => (_unit(value) * 100).round();
}

/// Cook progress: title and percent, the track with the golden window
/// bracket, and the window range under it. The window pulses while the
/// doneness is inside it; the burn zone above the window pulses red while
/// the sausage overheats.
class CookProgressBar extends StatelessWidget {
  const CookProgressBar({
    required this.doneness,
    required this.targetMin,
    required this.targetMax,
    this.inWindow = false,
    this.overheating = false,
    this.windowPulseHz = 0,
    this.dangerPulseHz = 0,
    this.title = UiStrings.cookProgress,
    super.key,
  });

  final double doneness;
  final double targetMin;
  final double targetMax;
  final bool inWindow;
  final bool overheating;
  final double windowPulseHz;
  final double dangerPulseHz;
  final String title;

  static const Color _text = Color(0xFFFFFFFF);
  static const Color _window = Color(0xFF5BE36B);

  @override
  Widget build(BuildContext context) {
    final bar = CookBarGeometry(
      doneness: doneness,
      targetMin: targetMin,
      targetMax: targetMax,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final h = constraints.maxHeight;
        final w = constraints.maxWidth;
        final label = TextStyle(
          fontSize: h * 0.17,
          fontWeight: FontWeight.w800,
          color: _text,
        );
        return NineSliceBox(
          slice: UiArt.bar,
          fit: NineSliceFit.width,
          padding: EdgeInsets.fromLTRB(w * 0.05, h * 0.1, w * 0.05, h * 0.04),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(title, style: label),
                  const Spacer(),
                  Text(UiStrings.percent(bar.percent), style: label),
                ],
              ),
              SizedBox(height: h * 0.05),
              Expanded(child: _track(bar)),
              SizedBox(height: h * 0.03),
              Align(
                alignment: Alignment((bar.windowStart + bar.windowEnd) - 1, 0),
                child: Text(
                  bar.windowLabel,
                  style: label.copyWith(fontSize: h * 0.13, color: _window),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _track(CookBarGeometry bar) => Pulse(
    active: inWindow,
    hz: windowPulseHz,
    builder: (context, windowGlow, _) => Pulse(
      active: overheating,
      hz: dangerPulseHz,
      builder: (context, dangerGlow, _) => _BurnSnap(
        bar: bar,
        builder: (context, fill, flash) => Transform.scale(
          scaleY: 1 + _burnBump * flash,
          scaleX: 1 + _burnBump * 0.25 * flash,
          child: CustomPaint(
            painter: _CookTrackPainter(
              bar,
              fill: fill,
              burnFlash: flash,
              windowGlow: windowGlow,
              dangerGlow: dangerGlow,
            ),
          ),
        ),
      ),
    ),
  );

  static const double _burnBump = 0.18;
}

/// Eases the fill up to the full track when the sausage burns and reports a
/// `flash` that peaks shortly after the burn and fades back to `0`.
class _BurnSnap extends StatefulWidget {
  const _BurnSnap({required this.bar, required this.builder});

  final CookBarGeometry bar;
  final Widget Function(BuildContext context, double fill, double flash)
  builder;

  @override
  State<_BurnSnap> createState() => _BurnSnapState();
}

class _BurnSnapState extends State<_BurnSnap>
    with SingleTickerProviderStateMixin {
  static const Duration _duration = Duration(milliseconds: 450);
  static const double _fillShare = 0.45;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _duration,
    value: 1,
  );
  double _fromFill = 0;

  @override
  void didUpdateWidget(_BurnSnap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.bar.burnt && !oldWidget.bar.burnt) {
      _fromFill = oldWidget.bar.fill;
      _controller.forward(from: 0);
    } else if (!widget.bar.burnt && _controller.isAnimating) {
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) {
      final bar = widget.bar;
      final t = _controller.value;
      if (!bar.burnt || t >= 1) return widget.builder(context, bar.fill, 0);
      final grow = Curves.easeOutCubic.transform(
        (t / _fillShare).clamp(0, 1),
      );
      final flash = t < _fillShare
          ? Curves.easeOut.transform(t / _fillShare)
          : 1 - Curves.easeIn.transform((t - _fillShare) / (1 - _fillShare));
      return widget.builder(
        context,
        _fromFill + (bar.fill - _fromFill) * grow,
        flash,
      );
    },
  );
}

class _CookTrackPainter extends CustomPainter {
  _CookTrackPainter(
    this._bar, {
    required this.fill,
    required this.burnFlash,
    required this.windowGlow,
    required this.dangerGlow,
  });

  final CookBarGeometry _bar;
  final double fill;
  final double burnFlash;
  final double windowGlow;
  final double dangerGlow;

  static const Color _track = Color(0xFF0B0E13);
  static const Color _trackEdge = Color(0xFF3A3F4A);
  static const Color _fillTop = Color(0xFFFFB524);
  static const Color _fillBottom = Color(0xFFF08A00);
  static const Color _burntTop = Color(0xFFFF5A4A);
  static const Color _burntBottom = Color(0xFFC81E12);
  static const Color _flashTop = Color(0xFFFFD2C8);
  static const Color _flashBottom = Color(0xFFFF6A50);
  static const Color _window = Color(0x8C1E7A33);
  static const Color _windowEdge = Color(0xFF5BE36B);
  static const Color _windowLit = Color(0xE65BE36B);
  static const Color _danger = Color(0xFFFF3B2F);
  static const double _dangerMaxAlpha = 0.7;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    final track = RRect.fromRectAndRadius(Offset.zero & size, radius);
    canvas
      ..drawRRect(track, Paint()..color = _track)
      ..drawRRect(
        track,
        Paint()
          ..color = _trackEdge
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.height * 0.08,
      );

    final inset = size.height * 0.15;
    final inner = Rect.fromLTRB(
      inset,
      inset,
      size.width - inset,
      size.height - inset,
    );
    double x(double fraction) => inner.left + inner.width * fraction;

    final window = Rect.fromLTRB(
      x(_bar.windowStart),
      0,
      x(_bar.windowEnd),
      size.height,
    );
    canvas.drawRect(
      window,
      Paint()..color = Color.lerp(_window, _windowLit, windowGlow)!,
    );
    if (dangerGlow > 0 && _bar.windowEnd < 1) {
      canvas.drawRect(
        Rect.fromLTRB(window.right, inner.top, inner.right, inner.bottom),
        Paint()..color = _danger.withValues(alpha: _dangerMaxAlpha * dangerGlow),
      );
    }

    if (fill > 0) {
      final rect = Rect.fromLTRB(inner.left, inner.top, x(fill), inner.bottom);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(inner.height / 2)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: _bar.burnt
                ? [
                    Color.lerp(_burntTop, _flashTop, burnFlash)!,
                    Color.lerp(_burntBottom, _flashBottom, burnFlash)!,
                  ]
                : const [_fillTop, _fillBottom],
          ).createShader(rect),
      );
    }

    final edge = Paint()
      ..color = _windowEdge
      ..strokeWidth = size.height * 0.1;
    for (final dx in [window.left, window.right]) {
      canvas.drawLine(
        Offset(dx, -size.height * 0.08),
        Offset(dx, size.height * 1.08),
        edge,
      );
    }
  }

  @override
  bool shouldRepaint(_CookTrackPainter oldDelegate) =>
      oldDelegate.fill != fill ||
      oldDelegate.burnFlash != burnFlash ||
      oldDelegate._bar.burnt != _bar.burnt ||
      oldDelegate._bar.windowStart != _bar.windowStart ||
      oldDelegate._bar.windowEnd != _bar.windowEnd ||
      oldDelegate.windowGlow != windowGlow ||
      oldDelegate.dangerGlow != dangerGlow;
}
