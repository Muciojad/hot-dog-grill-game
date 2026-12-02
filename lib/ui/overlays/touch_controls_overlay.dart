import 'package:flutter/widgets.dart';

import '../art/ui_art.dart';
import '../text/ui_strings.dart';
import '../touch_controls.dart';
import '../widgets/pressable_image_button.dart';

/// On-screen tilt and Push buttons for the virtual controller.
class TouchControlsOverlay extends StatelessWidget {
  const TouchControlsOverlay(this._controls, {super.key});

  static const double _tiltHeightFactor = 0.82;

  final TouchControls _controls;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _sized(
          _tiltHeightFactor,
          PressableImageButton(
            image: UiArt.buttonTiltLeft,
            aspectRatio: UiArt.buttonTiltAspect,
            onPressedChanged: _controls.holdLeft,
            semanticLabel: UiStrings.tiltLeft,
          ),
        ),
        _sized(
          1,
          PressableImageButton(
            image: UiArt.buttonPush,
            aspectRatio: UiArt.buttonPushAspect,
            onPressed: _controls.push,
            semanticLabel: UiStrings.push,
          ),
        ),
        _sized(
          _tiltHeightFactor,
          PressableImageButton(
            image: UiArt.buttonTiltRight,
            aspectRatio: UiArt.buttonTiltAspect,
            onPressedChanged: _controls.holdRight,
            semanticLabel: UiStrings.tiltRight,
          ),
        ),
      ],
    );
  }

  static Widget _sized(double heightFactor, Widget button) =>
      FractionallySizedBox(heightFactor: heightFactor, child: button);
}
