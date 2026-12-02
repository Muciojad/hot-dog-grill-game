import 'dart:math' as math;
import 'dart:ui';

/// A 9-slice image: [center] (image pixels) is the part that stretches,
/// the borders around it keep their shape and scale uniformly.
final class NineSlice {
  const NineSlice({
    required this.asset,
    required this.width,
    required this.height,
    required this.center,
  });

  /// Path under `assets/images/` (Flame's image prefix).
  final String asset;

  /// Image size in pixels.
  final int width;
  final int height;
  final Rect center;

  String get assetPath => 'assets/images/$asset';

  double get fixedWidth => width - center.width;
  double get fixedHeight => height - center.height;

  /// Largest border scale at which the borders still fit into [size].
  double maxBorderScale(Size size) =>
      math.min(size.width / fixedWidth, size.height / fixedHeight);
}

/// Paints [image] cut as [slice] into [dst]; borders are drawn at
/// [borderScale] destination units per image pixel, clamped so they fit.
void paintNineSlice(
  Canvas canvas,
  Image image,
  NineSlice slice,
  Rect dst, {
  required double borderScale,
  required Paint paint,
}) {
  final scale = math.min(borderScale, slice.maxBorderScale(dst.size));
  if (!(scale > 0)) return;
  canvas
    ..save()
    ..translate(dst.left, dst.top)
    ..scale(scale)
    ..drawImageNine(
      image,
      slice.center,
      Rect.fromLTWH(0, 0, dst.width / scale, dst.height / scale),
      paint,
    )
    ..restore();
}
