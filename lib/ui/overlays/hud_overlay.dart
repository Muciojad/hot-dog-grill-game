import 'package:flutter/widgets.dart';

import '../../game/streak_counter_layout.dart';
import '../presenters/hud_presenter.dart';
import '../widgets/pulse.dart';
import '../widgets/timer_badge.dart';

/// HUD over the game field: the order timer in the top-left corner,
/// mirroring the streak counter bar drawn by the game (D-028). The timer
/// pulses while time runs out. The doneness bar lives in the bottom panel.
class HudOverlay extends StatelessWidget {
  const HudOverlay({
    required this.state,
    required this.dangerPulseHz,
    super.key,
  });

  final HudUiState state;
  final double dangerPulseHz;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const iconFraction = StreakCounterLayout.defaultIconToViewHeight;
        final margin =
            constraints.maxWidth * StreakCounterLayout.defaultMarginToViewWidth;
        final iconHeight = constraints.maxHeight * iconFraction;
        final height = iconHeight * StreakCounterLayout.defaultBarToIcon;
        return Stack(
          children: [
            Positioned(
              left: margin,
              top: margin + (iconHeight - height) / 2,
              height: height,
              child: Pulse(
                active: state.runningOut,
                hz: dangerPulseHz,
                builder: (context, glow, _) =>
                    TimerBadge(secondsLeft: state.secondsLeft, warning: glow),
              ),
            ),
          ],
        );
      },
    );
  }
}
