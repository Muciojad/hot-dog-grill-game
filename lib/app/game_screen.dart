import 'package:flutter/widgets.dart';

import '../core/input/virtual_input_sink.dart';
import '../game/field_layout.dart';
import '../game/streak_counter_layout.dart';
import '../ui/touch_controls.dart';
import '../ui/widgets/bottom_panel.dart';
import '../ui/widgets/timer_badge.dart';

/// HUD values shown until the HUD presenter (R-019/R-020) feeds real ones.
abstract final class HudPreview {
  static const double secondsLeft = 7;
  static const double doneness = 0.64;
  static const double targetMin = 0.78;
  static const double targetMax = 0.90;
}

/// Inside the 9:16 frame: the game field on top (its aspect is
/// [FieldLayout.aspect]) and the bottom panel under it.
class GameScreen extends StatefulWidget {
  const GameScreen({
    required this.gameView,
    required this.touchInput,
    super.key,
  });

  final Widget gameView;
  final VirtualInputSink touchInput;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final TouchControls _controls = TouchControls(widget.touchInput);

  static const TextStyle _textStyle = TextStyle(
    color: Color(0xFFFFFFFF),
    decoration: TextDecoration.none,
  );

  // Becomes the real mute switch in R-025.
  bool _soundOn = true;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final panelHeight = constraints.maxHeight * FieldLayout.panelFraction;
        final field = Size(
          constraints.maxWidth,
          constraints.maxHeight - panelHeight,
        );
        // No Material ancestor: without this, text gets debug underlines.
        return DefaultTextStyle(
          style: _textStyle,
          child: Column(
            children: [
              SizedBox.fromSize(
                size: field,
                child: Stack(
                  children: [
                    Positioned.fill(child: widget.gameView),
                    _timerBadge(field),
                  ],
                ),
              ),
              SizedBox(
                height: panelHeight,
                width: constraints.maxWidth,
                child: BottomPanel(
                  controls: _controls,
                  doneness: HudPreview.doneness,
                  targetMin: HudPreview.targetMin,
                  targetMax: HudPreview.targetMax,
                  soundOn: _soundOn,
                  onSoundToggle: () => setState(() => _soundOn = !_soundOn),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Mirrors the streak counter bar in the opposite corner.
  static Widget _timerBadge(Size field) {
    const iconFraction = StreakCounterLayout.defaultIconToViewHeight;
    final margin = field.width * StreakCounterLayout.defaultMarginToViewWidth;
    final iconHeight = field.height * iconFraction;
    final height = iconHeight * StreakCounterLayout.defaultBarToIcon;
    return Positioned(
      left: margin,
      top: margin + (iconHeight - height) / 2,
      height: height,
      child: const TimerBadge(secondsLeft: HudPreview.secondsLeft),
    );
  }
}
