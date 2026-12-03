import 'package:flutter/widgets.dart';

import '../art/ui_palette.dart';
import '../presenters/menu_presenter.dart';
import '../text/ui_strings.dart';
import '../text/ui_typography.dart';
import '../widgets/framed_screen.dart';
import '../widgets/grill_button.dart';
import '../widgets/highlighted_text.dart';
import '../widgets/stroked_text.dart';

/// Full-screen start menu: title, how to play, PLAY and the BLE connect
/// button. It hides the touch controls; only PLAY (or Enter) starts the run,
/// Push does not.
class StartMenuOverlay extends StatelessWidget {
  const StartMenuOverlay({
    required this.state,
    required this.onPlay,
    required this.onConnectBle,
    super.key,
  });

  final MenuUiState state;
  final VoidCallback onPlay;
  final VoidCallback onConnectBle;

  @override
  Widget build(BuildContext context) {
    return FramedScreen(
      scrim: UiPalette.menuScrim,
      scrimStops: UiPalette.menuScrimStops,
      builder: (context, w) => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.45),
            radius: 0.8,
            colors: [UiPalette.menuGlow, Color(0x00FF5A1F)],
          ),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(w * 0.06, w * 0.06, w * 0.06, w * 0.1),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    // Wider than the opening so the mockup's line breaks
                    // hold; the FittedBox scales it back down.
                    child: SizedBox(width: w * 1.1, child: _intro(w)),
                  ),
                ),
              ),
              SizedBox(height: w * 0.08),
              SizedBox(
                width: w * 0.72,
                height: w * 0.22,
                child: GrillButton(
                  label: UiStrings.play,
                  labelSize: w * 0.11,
                  onTap: onPlay,
                ),
              ),
              if (state.bleOffered) ...[
                SizedBox(height: w * 0.06),
                SizedBox(
                  width: w * 0.8,
                  height: w * 0.13,
                  child: GrillButton(
                    label: UiStrings.bleButton(state.bleStatus),
                    labelSize: w * 0.056,
                    style: GrillButtonStyle.outlined,
                    onTap: state.bleConnectEnabled ? onConnectBle : null,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _intro(double w) {
    final body = UiTypography.body(w * 0.056);
    final gap = SizedBox(height: w * 0.045);
    final title = UiTypography.headline(w * 0.17);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            children: [
              StrokedText(
                UiStrings.titleTop,
                style: title,
                gradient: UiPalette.titleHot,
                glow: UiPalette.headlineGlow,
              ),
              StrokedText(
                UiStrings.titleBottom,
                style: title,
                gradient: UiPalette.titleGold,
                glow: UiPalette.headlineGlow,
              ),
            ],
          ),
        ),
        gap,
        Text(
          UiStrings.subtitle,
          textAlign: TextAlign.center,
          style: UiTypography.subtitle(w * 0.078),
        ),
        gap,
        HighlightedText(
          UiStrings.howToSteer,
          style: body,
          accent: UiPalette.accent,
        ),
        gap,
        HighlightedText(
          UiStrings.howToPack,
          style: body,
          accent: UiPalette.accent,
        ),
        gap,
        Text(
          UiStrings.warning,
          textAlign: TextAlign.center,
          style: UiTypography.body(w * 0.056, color: UiPalette.accent),
        ),
      ],
    );
  }
}
