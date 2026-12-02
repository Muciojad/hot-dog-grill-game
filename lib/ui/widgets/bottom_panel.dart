import 'package:flutter/widgets.dart';

import '../art/ui_art.dart';
import 'audio_toggle_button.dart';

/// Bottom panel under the game field: the cook bar (a [CookProgressBar]),
/// sound toggle and an optional controls row (`null` keeps the plate empty
/// there). All sizes follow the panel width.
class BottomPanel extends StatelessWidget {
  const BottomPanel({
    required this.cookBar,
    required this.soundOn,
    required this.onSoundToggle,
    this.controls,
    super.key,
  });

  final Widget cookBar;
  final bool soundOn;
  final VoidCallback onSoundToggle;
  final Widget? controls;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        return DecoratedBox(
          // The frame is always 9:16, so the plate's aspect always fits.
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage(UiArt.panel),
              fit: BoxFit.fill,
            ),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              w * 0.06,
              w * 0.045,
              w * 0.06,
              w * 0.045,
            ),
            child: Column(
              children: [
                SizedBox(
                  height: w * 0.17,
                  child: Row(
                    children: [
                      Expanded(
                        child: cookBar,
                      ),
                      SizedBox(width: w * 0.025),
                      SizedBox(
                        width: w * 0.11,
                        child: AudioToggleButton(
                          enabled: soundOn,
                          onToggle: onSoundToggle,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: w * 0.03),
                Expanded(child: controls ?? const SizedBox.shrink()),
              ],
            ),
          ),
        );
      },
    );
  }
}
