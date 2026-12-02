import 'game_assets.dart';
import 'view_bounds.dart';

/// Streak counter in the top-right corner of the view: a hot-dog icon
/// (bun with a cooked sausage) and the count to its left, on a dark bar.
/// Packed sausages fly into the icon, shrinking to the size of the sausage
/// drawn in it.
final class StreakCounterLayout {
  /// [sausageLength] is the visible length of the sausage on the grill.
  factory StreakCounterLayout({
    required ViewBounds view,
    required double sausageLength,
    double iconToViewHeight = defaultIconToViewHeight,
    double marginToViewWidth = defaultMarginToViewWidth,
    double sausageToBun = 0.85,
    double labelToIcon = 0.6,
    double labelGapToIcon = 0.15,
    int labelDigits = 3,
    double digitWidthToHeight = 0.62,
    double barToIcon = defaultBarToIcon,
  }) {
    if (!(sausageLength > 0) || sausageLength.isInfinite) {
      throw ArgumentError.value(
        sausageLength,
        'sausageLength',
        'must be finite and > 0',
      );
    }
    final iconHeight = view.height * iconToViewHeight;
    final iconWidth =
        iconHeight * ArtMetrics.bunOpaqueWidth / ArtMetrics.bunOpaqueHeight;
    final margin = view.width * marginToViewWidth;
    final barHeight = iconHeight * barToIcon;
    final barPad = barHeight * barPadToHeight;
    final barRight = view.width / 2 - margin;
    final iconCenterX = barRight - barPad - iconWidth / 2;
    final iconSausageLength = iconHeight * sausageToBun;
    final labelRight =
        iconCenterX - iconWidth / 2 - iconHeight * labelGapToIcon;
    final labelHeight = iconHeight * labelToIcon;
    final labelLeft =
        labelRight - labelDigits * digitWidthToHeight * labelHeight;
    return StreakCounterLayout._(
      iconCenterX: iconCenterX,
      iconCenterY: view.top + margin + iconHeight / 2,
      iconHeight: iconHeight,
      iconWidth: iconWidth,
      iconSausageLength: iconSausageLength,
      flightEndScale: iconSausageLength / sausageLength,
      labelRight: labelRight,
      labelHeight: labelHeight,
      barLeft: labelLeft - barPad,
      barRight: barRight,
      barHeight: barHeight,
    );
  }

  const StreakCounterLayout._({
    required this.iconCenterX,
    required this.iconCenterY,
    required this.iconHeight,
    required this.iconWidth,
    required this.iconSausageLength,
    required this.flightEndScale,
    required this.labelRight,
    required this.labelHeight,
    required this.barLeft,
    required this.barRight,
    required this.barHeight,
  });

  /// Shared with the timer badge in the opposite corner.
  static const double defaultIconToViewHeight = 0.075;
  static const double defaultMarginToViewWidth = 0.035;
  static const double defaultBarToIcon = 1.15;

  /// Space between the bar ends and its content, as a share of its height.
  static const double barPadToHeight = 0.22;

  /// Icon centre in world coordinates — also where the flight ends.
  final double iconCenterX;
  final double iconCenterY;

  /// Visible (opaque) bun size in the icon.
  final double iconHeight;
  final double iconWidth;

  /// Visible length of the sausage lying in the icon's bun.
  final double iconSausageLength;

  /// Scale of the flying sausage when it reaches the icon.
  final double flightEndScale;

  /// Right edge and font height of the count, vertically centred on the icon.
  final double labelRight;
  final double labelHeight;

  /// Background bar behind the count and icon, vertically centred on the
  /// icon; wide enough for the configured number of digits.
  final double barLeft;
  final double barRight;
  final double barHeight;

  /// Bun sprite size including its transparent margins.
  double get bunSpriteHeight => iconHeight / ArtMetrics.bunOpaqueHeight;
  double get bunSpriteWidth => bunSpriteHeight * ArtMetrics.bunAspect;

  /// Icon sausage sprite size including its transparent margins.
  double get sausageSpriteHeight =>
      iconSausageLength / ArtMetrics.sausageOpaqueHeight;
  double get sausageSpriteWidth =>
      sausageSpriteHeight * ArtMetrics.sausageAspect;
}
