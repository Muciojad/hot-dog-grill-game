import '../ui/art/ui_art.dart';
import 'game_assets.dart';
import 'view_bounds.dart';

/// The game field: the top part of the 9:16 frame above the bottom panel.
/// The camera shows the field frame's outer edge; its opening spans the
/// walls (`±grillWidth / 2`) and is centred on `y = 0`, where the sausage
/// rolls. The grate and coals behind it are cropped vertically.
final class FieldLayout implements ViewBounds {
  factory FieldLayout(double grillWidth) {
    if (!(grillWidth > 0) || grillWidth.isInfinite) {
      throw ArgumentError.value(grillWidth, 'grillWidth', 'must be > 0');
    }
    final frameScale = grillWidth / UiArt.fieldOpeningWidth;
    final width = UiArt.fieldFrame.width * frameScale;
    final height = width / aspect;
    const openingOffsetPx =
        (UiArt.fieldOpeningBottom - UiArt.fieldOpeningTop) / 2;
    return FieldLayout._(
      width: width,
      height: height,
      centerY: openingOffsetPx * frameScale,
      frameScale: frameScale,
    );
  }

  const FieldLayout._({
    required this.width,
    required this.height,
    required this.centerY,
    required this.frameScale,
  });

  /// Share of the 9:16 frame height taken by the bottom panel.
  static const double panelFraction = 0.30;

  /// Field width / height.
  static const double aspect = ArtMetrics.grateAspect / (1 - panelFraction);

  @override
  final double width;
  @override
  final double height;

  /// View centre; slightly below `y = 0` as the frame's bottom border is
  /// thicker than the top one.
  final double centerY;

  /// World units per field-frame image pixel.
  final double frameScale;

  @override
  double get top => centerY - height / 2;

  /// Opening of the field frame, in world units.
  double get openingTop => top + UiArt.fieldOpeningTop * frameScale;
  double get openingBottom =>
      top + height - UiArt.fieldOpeningBottom * frameScale;
  double get openingLeft => -width / 2 + UiArt.fieldOpeningLeft * frameScale;
  double get openingRight => width / 2 - UiArt.fieldOpeningRight * frameScale;

  /// How far the grill art reaches under the frame border, so no gap
  /// opens at the inner edge; the frame's rounded outer corners stay clear.
  double get clipBleed => _clipBleedPx * frameScale;
  double get clipCornerRadius =>
      (UiArt.fieldOpeningCornerRadius + _clipBleedPx) * frameScale;

  static const double _clipBleedPx = 20;
}
