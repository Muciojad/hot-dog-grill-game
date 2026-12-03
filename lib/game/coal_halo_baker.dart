import 'dart:math' as math;
import 'dart:typed_data';

/// A mask baked for `shaders/coal_bed.frag`, opaque grey RGBA.
typedef BakedMask = ({Uint8List rgba, int width, int height});

/// Precomputes the coal shader's halo (share of hot pixels on two rings of
/// six taps around each pixel) once at load, so the shader reads it with a
/// single texture sample instead of twelve (R-037).
abstract final class CoalHaloBaker {
  static const List<(double, double)> _taps = [
    (1, 0),
    (0.5, 0.866),
    (-0.5, 0.866),
    (-1, 0),
    (-0.5, -0.866),
    (0.5, -0.866),
    (2 * 0.866, 2 * 0.5),
    (0, 2),
    (-2 * 0.866, 2 * 0.5),
    (-2 * 0.866, -2 * 0.5),
    (0, -2),
    (2 * 0.866, -2 * 0.5),
  ];

  /// Bakes the halo of a [width] × [height] RGBA image at `1/downscale`
  /// resolution; [radiusX]/[radiusY] are the inner ring radii in source
  /// pixels. Taps outside the image clamp to its edge, like the sampler.
  static BakedMask bake({
    required Uint8List rgba,
    required int width,
    required int height,
    required double radiusX,
    required double radiusY,
    int downscale = 4,
  }) {
    assert(width > 0 && height > 0 && downscale > 0);
    assert(rgba.length >= width * height * 4);
    final hot = _hotMask(rgba, width * height);
    final outW = math.max(1, (width / downscale).ceil());
    final outH = math.max(1, (height / downscale).ceil());
    final out = Uint8List(outW * outH * 4);
    for (var oy = 0; oy < outH; oy++) {
      final sy = (oy + 0.5) / outH * height;
      for (var ox = 0; ox < outW; ox++) {
        final sx = (ox + 0.5) / outW * width;
        var sum = 0.0;
        for (final (dx, dy) in _taps) {
          final px = (sx + dx * radiusX).floor().clamp(0, width - 1);
          final py = (sy + dy * radiusY).floor().clamp(0, height - 1);
          sum += hot[py * width + px];
        }
        final value = (sum / _taps.length * 255).round();
        final o = (oy * outW + ox) * 4;
        out
          ..[o] = value
          ..[o + 1] = value
          ..[o + 2] = value
          ..[o + 3] = 255;
      }
    }
    return (rgba: out, width: outW, height: outH);
  }

  /// `hotMask` of the shader: red cracks stand out from the grey stones.
  static double hotMask(int r, int b) => _smoothstep(0.2, 0.6, (r - b) / 255);

  static Float32List _hotMask(Uint8List rgba, int pixels) {
    final hot = Float32List(pixels);
    for (var i = 0; i < pixels; i++) {
      hot[i] = hotMask(rgba[i * 4], rgba[i * 4 + 2]);
    }
    return hot;
  }

  static double _smoothstep(double e0, double e1, double x) {
    final t = ((x - e0) / (e1 - e0)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }
}
