import '../ui/art/ui_art.dart';
import 'view_bounds.dart';

/// Image file names under `assets/images/` (Flame's default image prefix).
abstract final class GameAssets {
  /// Glowing coals, 9:16 like the grate; the coal shader derives the cold
  /// look and the heat masks from it.
  static const String coals = 'coals_burning.jpg';
  static const String grillGrate = 'grill_grate.png';
  static const String sausageRaw = 'sausage_raw.png';
  static const String sausageCooked = 'sausage_cooked.png';
  static const String sausageBurnt = 'sausage_burnt.png';
  static const String bun = 'hotdog_bun_open.png';

  /// White effect sprites tinted in code (D-009).
  static const String smokePuff = 'smoke_puff.png';
  static const String burstStar = 'burst_star.png';

  /// Images loaded up front by the game, before any component needs them.
  static const List<String> preload = [
    coals,
    grillGrate,
    sausageRaw,
    sausageCooked,
    sausageBurnt,
    bun,
    smokePuff,
    burstStar,
    fieldFrame,
    bar,
  ];

  static const String fieldFrame = UiArt.fieldFrameAsset;
  static const String bar = UiArt.barAsset;
}

/// Opaque bounds measured in the PNGs, as fractions of the image size; all
/// are centred. Sprites are scaled so these bounds match the physics bodies
/// (D-014) — re-measure after regenerating the art.
abstract final class ArtMetrics {
  /// `sausage_*.png`: opaque 75×397 px of 256×512.
  static const double sausageAspect = 256 / 512;
  static const double sausageOpaqueWidth = 75 / 256;
  static const double sausageOpaqueHeight = 397 / 512;
  static const double sausageHeightToWidth = 397 / 75;

  /// Visible sausage length (= body height) for a body [halfWidth].
  static double sausageLength(double halfWidth) =>
      2 * halfWidth * sausageHeightToWidth;

  /// `grill_grate.png` is 1152×2048 (9:16) and fills the whole game frame:
  /// opening between the side rails 1004 px wide and centred, frame from
  /// y = 97 to y = 1688 px; the margin below is left for the HUD.
  static const double grateAspect = 1152 / 2048;
  static const double grateInnerWidth = 1004 / 1152;
  static const double grateFrameTop = 97 / 2048;
  static const double grateFrameBottom = 1688 / 2048;

  /// `hotdog_bun_open.png` is 512×512, opaque 220×426 px, vertical like
  /// the sausage.
  static const double bunAspect = 1;
  static const double bunOpaqueWidth = 220 / 512;
  static const double bunOpaqueHeight = 426 / 512;
}

/// World placement of the 9:16 grate sprite: its opening spans the walls
/// (`±grillWidth / 2`) and its frame is centred on `y = 0`, where the
/// sausage rolls. The camera shows only the part inside [FieldLayout].
final class GrateLayout implements ViewBounds {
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

  @override
  final double width;
  @override
  final double height;

  /// Sprite centre below the origin (Flame's `y` grows downwards).
  final double centerY;

  /// Height of the grate frame, from the top bar to the bottom one.
  final double frameHeight;

  /// Top edge of the sprite.
  @override
  double get top => centerY - height / 2;
}
