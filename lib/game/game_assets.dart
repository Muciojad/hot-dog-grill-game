/// Image file names under `assets/images/` (Flame's default image prefix).
abstract final class GameAssets {
  /// Glowing coals, 9:16 like the grate; the coal shader derives the cold
  /// look and the heat masks from it.
  static const String coals = 'coals_burning.jpg';
  static const String grillGrate = 'grill_grate.png';
  static const String sausageRaw = 'sausage_raw.png';
  static const String sausageCooked = 'sausage_cooked.png';
  static const String sausageBurnt = 'sausage_burnt.png';

  /// Images loaded up front by the game, before any component needs them.
  static const List<String> preload = [
    coals,
    grillGrate,
    sausageRaw,
    sausageCooked,
    sausageBurnt,
  ];
}

/// Opaque bounds measured in the PNGs, as fractions of the image size; all
/// are centred. Sprites are scaled so these bounds match the physics bodies
/// (D-014) — re-measure after regenerating the art.
abstract final class ArtMetrics {
  /// `sausage_*.png`: opaque 75×397 px of 256×512.
  static const double sausageOpaqueWidth = 75 / 256;
  static const double sausageOpaqueHeight = 397 / 512;
  static const double sausageHeightToWidth = 397 / 75;

  /// `grill_grate.png` is 1152×2048 (9:16) and fills the whole game frame:
  /// opening between the side rails 1004 px wide and centred, frame from
  /// y = 97 to y = 1688 px; the margin below is left for the HUD.
  static const double grateAspect = 1152 / 2048;
  static const double grateInnerWidth = 1004 / 1152;
  static const double grateFrameTop = 97 / 2048;
  static const double grateFrameBottom = 1688 / 2048;
}

/// World placement of the grate sprite, which is also the whole visible
/// world: its opening spans the walls (`±grillWidth / 2`) and its frame is
/// centred on `y = 0`, where the sausage rolls.
final class GrateLayout {
  factory GrateLayout(double grillWidth) {
    final width = grillWidth / ArtMetrics.grateInnerWidth;
    final height = width / ArtMetrics.grateAspect;
    const frameMid =
        (ArtMetrics.grateFrameTop + ArtMetrics.grateFrameBottom) / 2;
    return GrateLayout._(
      width: width,
      height: height,
      centerY: height * (0.5 - frameMid),
      frameHeight:
          height * (ArtMetrics.grateFrameBottom - ArtMetrics.grateFrameTop),
    );
  }

  const GrateLayout._({
    required this.width,
    required this.height,
    required this.centerY,
    required this.frameHeight,
  });

  final double width;
  final double height;

  /// Sprite centre below the origin (Flame's `y` grows downwards).
  final double centerY;

  /// Height of the grate frame, from the top bar to the bottom one.
  final double frameHeight;
}
