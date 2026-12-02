import 'game_assets.dart';

/// Streak counter in the top-right corner of the 9:16 view: a hot-dog icon
/// (bun with a cooked sausage) and the count to its left. Packed sausages
/// fly into the icon, shrinking to the size of the sausage drawn in it.
final class StreakCounterLayout {
  /// [sausageLength] is the visible length of the sausage on the grill.
  factory StreakCounterLayout({
    required GrateLayout grate,
    required double sausageLength,
    double iconToViewHeight = 0.075,
    double marginToViewWidth = 0.035,
    double sausageToBun = 0.85,
    double labelToIcon = 0.6,
    double labelGapToIcon = 0.15,
  }) {
    if (!(sausageLength > 0) || sausageLength.isInfinite) {
      throw ArgumentError.value(
        sausageLength,
        'sausageLength',
        'must be finite and > 0',
      );
    }
    final iconHeight = grate.height * iconToViewHeight;
    final iconWidth =
        iconHeight * ArtMetrics.bunOpaqueWidth / ArtMetrics.bunOpaqueHeight;
    final margin = grate.width * marginToViewWidth;
    final iconCenterX = grate.width / 2 - margin - iconWidth / 2;
    final iconSausageLength = iconHeight * sausageToBun;
    return StreakCounterLayout._(
      iconCenterX: iconCenterX,
      iconCenterY: grate.top + margin + iconHeight / 2,
      iconHeight: iconHeight,
      iconWidth: iconWidth,
      iconSausageLength: iconSausageLength,
      flightEndScale: iconSausageLength / sausageLength,
      labelRight: iconCenterX - iconWidth / 2 - iconHeight * labelGapToIcon,
      labelHeight: iconHeight * labelToIcon,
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
  });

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

  /// Bun sprite size including its transparent margins.
  double get bunSpriteHeight => iconHeight / ArtMetrics.bunOpaqueHeight;
  double get bunSpriteWidth => bunSpriteHeight * ArtMetrics.bunAspect;

  /// Icon sausage sprite size including its transparent margins.
  double get sausageSpriteHeight =>
      iconSausageLength / ArtMetrics.sausageOpaqueHeight;
  double get sausageSpriteWidth =>
      sausageSpriteHeight * ArtMetrics.sausageAspect;
}
