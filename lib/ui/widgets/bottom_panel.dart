import 'package:flutter/widgets.dart';

import '../art/ui_art.dart';
import 'audio_toggle_button.dart';
import 'cook_progress_bar.dart';

/// Bottom panel under the game field: cook progress, sound toggle and an
/// optional controls row (`null` keeps the plate empty there).
/// All sizes follow the panel width.
class BottomPanel extends StatelessWidget {
  const BottomPanel({
    required this.doneness,
    required this.targetMin,
    required this.targetMax,
    required this.soundOn,
    required this.onSoundToggle,
    this.controls,
    super.key,
  });

  final double doneness;
  final double targetMin;
  final double targetMax;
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
                        child: CookProgressBar(
                          doneness: doneness,
                          targetMin: targetMin,
                          targetMax: targetMax,
                        ),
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
