import 'package:flutter/widgets.dart';

import '../art/ui_art.dart';
import 'nine_slice_box.dart';

/// `mm:ss` of the time left, rounded up so `00:00` means the time is up.
/// Negative and non-finite values show `00:00`.
String formatTimeLeft(double seconds) {
  final whole = seconds.isFinite && seconds > 0 ? seconds.ceil() : 0;
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(whole ~/ 60)}:${two(whole % 60)}';
}

/// Clock icon and the time left on a dark bar; scales with its height.
/// [warning] in `[0, 1]` tints the time red and swells it.
class TimerBadge extends StatelessWidget {
  const TimerBadge({required this.secondsLeft, this.warning = 0, super.key});

  final double secondsLeft;
  final double warning;

  static const Color _text = Color(0xFFFFFFFF);
  static const Color _warningText = Color(0xFFFF4A3D);
  static const double _warningSwell = 0.15;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final h = constraints.maxHeight;
        return NineSliceBox(
          slice: UiArt.bar,
          padding: EdgeInsets.symmetric(horizontal: h * 0.22),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SizedBox(
                height: h * 0.7,
                child: Image.asset(UiArt.timeIcon, fit: BoxFit.contain),
              ),
              SizedBox(width: h * 0.15),
              Transform.scale(
                scale: 1 + _warningSwell * warning,
                child: Text(
                  formatTimeLeft(secondsLeft),
                  style: TextStyle(
                    fontSize: h * 0.5,
                    fontWeight: FontWeight.w800,
                    color: Color.lerp(_text, _warningText, warning),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
