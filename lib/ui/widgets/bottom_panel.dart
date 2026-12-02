import 'package:flutter/widgets.dart';

import '../art/ui_art.dart';
import '../touch_controls.dart';
import 'audio_toggle_button.dart';
import 'cook_progress_bar.dart';
import 'pressable_image_button.dart';

/// Bottom panel under the game field: cook progress, sound toggle and the
/// on-screen controls. All sizes follow the panel width.
class BottomPanel extends StatelessWidget {
  const BottomPanel({
    required this.controls,
    required this.doneness,
    required this.targetMin,
    required this.targetMax,
    required this.soundOn,
    required this.onSoundToggle,
    super.key,
  });

  final TouchControls controls;
  final double doneness;
  final double targetMin;
  final double targetMax;
  final bool soundOn;
  final VoidCallback onSoundToggle;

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
                Expanded(child: _ControlsRow(controls)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ControlsRow extends StatelessWidget {
  const _ControlsRow(this._controls);

  final TouchControls _controls;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _sized(
          0.82,
          PressableImageButton(
            image: UiArt.buttonTiltLeft,
            aspectRatio: UiArt.buttonTiltAspect,
            onPressedChanged: _controls.holdLeft,
            semanticLabel: 'Tilt left',
          ),
        ),
        _sized(
          1,
          PressableImageButton(
            image: UiArt.buttonPush,
            aspectRatio: UiArt.buttonPushAspect,
            onPressed: _controls.push,
            semanticLabel: 'Push',
          ),
        ),
        _sized(
          0.82,
          PressableImageButton(
            image: UiArt.buttonTiltRight,
            aspectRatio: UiArt.buttonTiltAspect,
            onPressedChanged: _controls.holdRight,
            semanticLabel: 'Tilt right',
          ),
        ),
      ],
    );
  }

  static Widget _sized(double heightFactor, Widget button) =>
      FractionallySizedBox(heightFactor: heightFactor, child: button);
}
