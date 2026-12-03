import 'package:flutter/widgets.dart';

import '../../game/streak_counter_layout.dart';
import '../presenters/hud_presenter.dart';
import '../widgets/audio_toggle_button.dart';
import '../widgets/pulse.dart';
import '../widgets/timer_badge.dart';

/// HUD over the game field: the order timer in the top-left corner,
/// mirroring the streak counter bar drawn by the game (D-028), with the
/// sound toggle under it. The timer pulses while time runs out. The doneness
/// bar lives in the bottom panel.
class HudOverlay extends StatelessWidget {
  const HudOverlay({
    required this.state,
    required this.dangerPulseHz,
    required this.soundOn,
    required this.onSoundToggle,
    super.key,
  });

  /// Sound toggle side and its gap under the timer, as view-width fractions.
  static const double soundSizeToViewWidth = 0.11;
  static const double soundGapToViewWidth = 0.015;

  final HudUiState state;
  final double dangerPulseHz;
  final bool soundOn;
  final VoidCallback onSoundToggle;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const iconFraction = StreakCounterLayout.defaultIconToViewHeight;
        final margin =
            constraints.maxWidth * StreakCounterLayout.defaultMarginToViewWidth;
        final iconHeight = constraints.maxHeight * iconFraction;
        final height = iconHeight * StreakCounterLayout.defaultBarToIcon;
        final timerTop = margin + (iconHeight - height) / 2;
        final soundSize = constraints.maxWidth * soundSizeToViewWidth;
        return Stack(
          children: [
            Positioned(
              left: margin,
              top: timerTop,
              height: height,
              child: Pulse(
                active: state.runningOut,
                hz: dangerPulseHz,
                builder: (context, glow, _) =>
                    TimerBadge(secondsLeft: state.secondsLeft, warning: glow),
              ),
            ),
            Positioned(
              left: margin,
              top:
                  timerTop +
                  height +
                  constraints.maxWidth * soundGapToViewWidth,
              width: soundSize,
              height: soundSize,
              child: AudioToggleButton(
                enabled: soundOn,
                onToggle: onSoundToggle,
              ),
            ),
          ],
        );
      },
    );
  }
}
