import 'dart:typed_data';

import '../core/simulation/flare_cycle.dart';
import 'view_mapping.dart';

/// Look constants of `shaders/coal_bed.frag` that are not driven by heat.
final class CoalShaderTuning {
  const CoalShaderTuning({
    this.flickerDepth = 0.5,
    this.flickerSpeed = 1.1,
    this.yellowThreshold = 0.7,
    this.coldBrightness = 0.55,
    this.flareBoost = 0.3,
    this.glowStrength = 1.4,
    this.glowRadius = 0.014,
  });

  /// Relative flicker of the glow brightness; multiplicative, so cold coals
  /// stay dark.
  final double flickerDepth;

  /// Noise drift in lattice cells per second.
  final double flickerSpeed;

  /// Intensity at which yellow flames from the art start to show.
  final double yellowThreshold;

  /// Brightness of the cold (desaturated) coal stones.
  final double coldBrightness;

  /// Extra brightness added to the hot pixels of an active Flare-Up zone.
  final double flareBoost;

  /// Brightness of the glow spilling from hot cracks onto nearby stones.
  final double glowStrength;

  /// Reach of that glow, as a fraction of the coal bed width; baked into
  /// the halo texture at load (`CoalHaloBaker`), not a uniform.
  final double glowRadius;
}

/// Float uniforms of `shaders/coal_bed.frag`, refreshed every frame into a
/// single preallocated buffer.
final class CoalBedUniforms {
  CoalBedUniforms({
    required this._look,
    required double openingWidth,
    required int sourceCellCount,
    this._tuning = const CoalShaderTuning(),
  }) : _levels = List<double>.filled(sourceCellCount, 0) {
    final openingMin = (1 - openingWidth) / 2;
    values
      ..[frameIndex + 1] = openingMin
      ..[frameIndex + 2] = 1 - openingMin
      ..[frameIndex + 3] = _look.zoneHalfWidth
      ..[tuningIndex] = _tuning.flickerDepth
      ..[tuningIndex + 1] = _tuning.yellowThreshold
      ..[tuningIndex + 2] = _tuning.coldBrightness
      ..[tuningIndex + 3] = _tuning.flareBoost
      ..[glowIndex] = _tuning.glowStrength;
  }

  static const int shaderCellCount = 16;

  /// Must match `FLICKER_PERIOD` in the shader, where the noise repeats.
  static const double flickerPeriod = 16;
  static const double _maxStoredPhase = flickerPeriod - 1e-3;

  static const int sizeIndex = 0;
  static const int frameIndex = 2;
  static const int cellsIndex = 6;
  static const int flareIndex = cellsIndex + shaderCellCount;
  static const int tuningIndex = flareIndex + 3;

  /// Uniforms from here on are look constants, set once.
  static const int staticIndex = tuningIndex;
  static const int glowIndex = tuningIndex + 4;
  static const int length = glowIndex + 1;

  final CoalGlowLook _look;
  final CoalShaderTuning _tuning;

  CoalShaderTuning get tuning => _tuning;
  final List<double> _levels;
  final Float32List values = Float32List(length);
  final Float32List _cells = Float32List(shaderCellCount);
  double _flickerPhase = 0;

  /// Writes the frame's uniforms; [cells] must have the source cell count.
  void update({
    required double width,
    required double height,
    required double dt,
    required List<double> cells,
    required FlarePhase flare,
  }) {
    if (dt > 0 && dt.isFinite) {
      _flickerPhase =
          (_flickerPhase + dt * _tuning.flickerSpeed) % flickerPeriod;
      // Float32 storage would round a phase just below the period up to it.
      if (_flickerPhase > _maxStoredPhase) _flickerPhase = 0;
    }
    for (var i = 0; i < _levels.length; i++) {
      _levels[i] = _look.intensityFor(cells[i]);
    }
    resampleCells(_levels, _cells);
    final glow = _look.flareGlow(flare);
    values
      ..[sizeIndex] = width
      ..[sizeIndex + 1] = height
      ..[frameIndex] = _flickerPhase
      ..setAll(cellsIndex, _cells)
      ..[flareIndex] = glow.zoneCenter
      ..[flareIndex + 1] = glow.telegraph
      ..[flareIndex + 2] = glow.active;
  }
}

/// Linearly resamples [source] cells into [target] cells spanning the same
/// range by cell centres; non-finite source values count as `0`.
void resampleCells(List<double> source, List<double> target) {
  final n = source.length;
  final m = target.length;
  if (m == 0) return;
  if (n == 0) {
    target.fillRange(0, m, 0);
    return;
  }
  for (var j = 0; j < m; j++) {
    final f = ((j + 0.5) * n / m - 0.5).clamp(0.0, n - 1.0);
    final i0 = f.floor();
    final i1 = i0 + 1 < n ? i0 + 1 : i0;
    final t = f - i0;
    final a = _finiteOrZero(source[i0]);
    final b = _finiteOrZero(source[i1]);
    target[j] = t == 0 ? a : a + (b - a) * t;
  }
}

double _finiteOrZero(double v) => v.isFinite ? v : 0;
