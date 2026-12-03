import 'dart:math' as math;
import 'dart:typed_data';

import 'coal_halo_baker.dart';

/// Precomputes the coal shader's flicker noise (R-037): value noise over
/// one `period × period` lattice tile, which repeats exactly, so the shader
/// reads it with one wrapped texture sample instead of four hashed `sin`s
/// per noise octave.
abstract final class CoalNoiseBaker {
  /// Must match `FLICKER_PERIOD` in the shader.
  static const int period = 16;

  /// [texelsPerCell] texels per lattice cell, square tile.
  static BakedMask bake({int texelsPerCell = 16}) {
    assert(texelsPerCell > 0);
    final side = period * texelsPerCell;
    final out = Uint8List(side * side * 4);
    for (var ty = 0; ty < side; ty++) {
      final y = (ty + 0.5) / texelsPerCell;
      for (var tx = 0; tx < side; tx++) {
        final value = (valueNoise((tx + 0.5) / texelsPerCell, y) * 255).round();
        final o = (ty * side + tx) * 4;
        out
          ..[o] = value
          ..[o + 1] = value
          ..[o + 2] = value
          ..[o + 3] = 255;
      }
    }
    return (rgba: out, width: side, height: side);
  }

  /// Smoothly interpolated lattice noise in `[0, 1]`, as `valueNoise` of
  /// the shader before R-037.
  static double valueNoise(double x, double y) {
    final ix = x.floorToDouble();
    final iy = y.floorToDouble();
    final fx = x - ix;
    final fy = y - iy;
    final ux = fx * fx * (3 - 2 * fx);
    final uy = fy * fy * (3 - 2 * fy);
    final a = hash(ix, iy);
    final b = hash(ix + 1, iy);
    final c = hash(ix, iy + 1);
    final d = hash(ix + 1, iy + 1);
    final top = a + (b - a) * ux;
    final bottom = c + (d - c) * ux;
    return top + (bottom - top) * uy;
  }

  /// Pseudo-random `[0, 1)` per lattice point, repeating every [period].
  static double hash(double x, double y) {
    final px = x % period;
    final py = y % period;
    final h = math.sin(px * 127.1 + py * 311.7) * 43758.5453;
    return h - h.floorToDouble();
  }
}
