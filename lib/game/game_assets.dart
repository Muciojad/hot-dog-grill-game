/// Image file names under `assets/images/` (Flame's default image prefix).
abstract final class GameAssets {
  static const String grillCoals = 'grill_bg_coals.png';
  static const String grillGrate = 'grill_grate.png';
  static const String sausageRaw = 'sausage_raw.png';
  static const String sausageCooked = 'sausage_cooked.png';
  static const String sausageBurnt = 'sausage_burnt.png';
  static const String flameGlow = 'flame_glow.png';

  /// Images loaded up front by the game, before any component needs them.
  static const List<String> preload = [
    grillCoals,
    grillGrate,
    sausageRaw,
    sausageCooked,
    sausageBurnt,
    flameGlow,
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

  /// `grill_grate.png`: inner opening 800 px wide, outer frame 892×574 px,
  /// all of 1024×1024.
  static const double grateInnerWidth = 800 / 1024;
  static const double grateOuterWidth = 892 / 1024;
  static const double grateOuterHeight = 574 / 1024;

  /// Side of the grate sprite whose inner opening spans [grillWidth].
  static double grateSideFor(double grillWidth) => grillWidth / grateInnerWidth;
}
