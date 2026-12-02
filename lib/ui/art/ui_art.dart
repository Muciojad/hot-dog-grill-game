import 'dart:ui';

import 'nine_slice.dart';

/// UI art under `assets/images/ui/`, shared by Flame and Flutter widgets.
/// Slices are measured in the PNGs — re-measure after regenerating the art.
abstract final class UiArt {
  static const String barAsset = 'ui/bar.png';
  static const String fieldFrameAsset = 'ui/field_frame.png';

  /// Dark rounded bar: timer, streak and cook-progress backgrounds.
  static const NineSlice bar = NineSlice(
    asset: barAsset,
    width: 1007,
    height: 179,
    center: Rect.fromLTRB(60, 50, 947, 129),
  );

  /// Rusty plate behind the bottom panel, drawn whole (its scratches would
  /// smear in a 9-slice). Cut from `alternate-lower-panel.png` with rounded
  /// corners and resized to the panel's fixed 15:8 (1152×614 px).
  static const String panel = 'assets/images/ui/panel.png';
  static const double panelAspect = 1152 / 614;

  /// Metal frame around the game field with a transparent opening; the
  /// stretching band lies between the side rivets.
  static const NineSlice fieldFrame = NineSlice(
    asset: fieldFrameAsset,
    width: fieldFrameWidth,
    height: 1123,
    center: Rect.fromLTRB(83, 260, 940, 650),
  );

  /// Transparent opening of [fieldFrame]: x 83–939, y 103–1006 px.
  static const double fieldOpeningLeft = 83;
  static const double fieldOpeningRight = 90;
  static const double fieldOpeningTop = 103;
  static const double fieldOpeningBottom = 116;
  static const double fieldOpeningWidth =
      fieldFrameWidth - fieldOpeningLeft - fieldOpeningRight;
  static const int fieldFrameWidth = 1030;
  static const double fieldOpeningCornerRadius = 25;

  static const String buttonPush = 'assets/images/ui/button_push.png';
  static const String buttonTiltLeft = 'assets/images/ui/button_tilt_left.png';
  static const String buttonTiltRight =
      'assets/images/ui/button_tilt_right.png';
  static const String audio = 'assets/images/ui/audio.png';
  static const String timeIcon = 'assets/images/ui/time_icon.png';

  /// Image aspects (width / height): buttons 355×360 and 304×279 px,
  /// audio 141×144 px, time icon 106×107 px.
  static const double buttonPushAspect = 355 / 360;
  static const double buttonTiltAspect = 304 / 279;
  static const double audioAspect = 141 / 144;
  static const double timeIconAspect = 106 / 107;
}
