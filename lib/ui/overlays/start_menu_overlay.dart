import 'package:flutter/widgets.dart';

import '../art/ui_palette.dart';
import '../presenters/menu_presenter.dart';
import '../text/ui_strings.dart';
import '../widgets/bar_button.dart';

/// Start menu over the game field: title, PLAY (or Push), BLE connect.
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        return ColoredBox(
          color: UiPalette.menuScrim,
          child: Padding(
            padding: EdgeInsets.all(w * 0.08),
            child: Column(
              children: [
                const Spacer(flex: 2),
                Text(
                  UiStrings.title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: w * 0.12,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                    color: UiPalette.accent,
                  ),
                ),
                SizedBox(height: w * 0.04),
                Text(
                  UiStrings.best(state.best),
                  style: TextStyle(
                    fontSize: w * 0.05,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: w * 0.55,
                  height: w * 0.16,
                  child: BarButton(label: UiStrings.play, onTap: onPlay),
                ),
                SizedBox(height: w * 0.025),
                Text(UiStrings.pushToStart, style: TextStyle(fontSize: w * 0.04)),
                SizedBox(height: w * 0.06),
                if (state.bleOffered)
                  SizedBox(
                    width: w * 0.72,
                    height: w * 0.11,
                    child: BarButton(
                      label: UiStrings.bleButton(state.bleStatus),
                      onTap: state.bleConnectEnabled ? onConnectBle : null,
                    ),
                  ),
                const Spacer(flex: 2),
                Text(
                  UiStrings.menuStatus(state.activeInput, state.configSource),
                  style: TextStyle(
                    fontSize: w * 0.032,
                    color: UiPalette.mutedText,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
