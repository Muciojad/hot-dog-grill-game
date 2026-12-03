import 'dart:math' as math;
import 'dart:ui';

import '../../config/game_config.dart';
import '../juice/particle_pool.dart';

/// Look of the puff and flame effects; sizes in metres.
abstract final class VfxLook {
  static const Color steam = Color(0xB3FFFFFF);
  static const Color smoke = Color(0xE0201A18);

  static const double puffStartSize = 1.0;
  static const double puffEndSize = 2.6;
  static const double steamRiseMps = 1.6;
  static const double smokeRiseMps = 1.1;
  static const double puffSpreadMps = 0.4;

  /// Flames lick upwards (screen up) and shrink as they cool.
  static const double flameRiseMps = 3.2;
  static const Color flameCore = Color(0xFFFFF2B0);
  static const Color flameMid = Color(0xFFFF9A1F);
  static const Color flameEdge = Color(0xFFE5340B);

  /// A flame tongue is this much narrower / taller than its radius.
  static const double flameWidthShare = 0.7;
  static const double flameHeightShare = 1.25;

  /// Flames reach a bit past the sausage ends.
  static const double flameSpreadShare = 1.6;

  /// Flare-Up sparks start from the hottest middle of the zone.
  static const double sparkZoneShare = 0.5;

  /// The burst star grows from this scale to full size.
  static const double starStartScale = 0.3;
}

/// Smoke/steam puffs (tinted `smoke_puff` sprite, D-009) and flame tongues,
/// spawned into the [ParticlePool] (R-037).
final class VfxParticles {
  VfxParticles({required this._juice, required this._random});

  final JuiceConfig _juice;
  final math.Random _random;

  /// Up to [count] rising puffs spread along a vertical segment of
  /// [halfHeight] around ([x], [y]) (the sausage is vertical).
  void puffs(
    ParticlePool pool, {
    required double x,
    required double y,
    required int count,
    required Color color,
    required double lifetimeSec,
    required double riseMps,
    required double halfHeight,
    double share = 1,
  }) {
    const spread = VfxLook.puffSpreadMps;
    for (var n = 0; n < count && pool.hasRoom(share: share); n++) {
      pool.spawn(
        kind: ParticleKind.puff,
        x: x + _signed(spread),
        y: y + _signed(halfHeight),
        vx: _signed(spread),
        vy: -riseMps * (0.7 + 0.6 * _unit()),
        lifeSec: lifetimeSec,
        size: 1,
        style: color.toARGB32(),
        seed: _unit(),
        share: share,
      );
    }
  }

  /// Up to [count] flame tongues along the sausage: they rise, flicker and
  /// cool from white-yellow to red.
  void flames(
    ParticlePool pool, {
    required double x,
    required double y,
    required int count,
    required double halfHeight,
  }) {
    for (var n = 0; n < count && pool.hasRoom(); n++) {
      pool.spawn(
        kind: ParticleKind.flame,
        x: x + _signed(0.35),
        y: y + _signed(halfHeight),
        vx: _signed(0.8),
        vy: -VfxLook.flameRiseMps * (0.6 + 0.8 * _unit()),
        lifeSec: _juice.burnFlameLifetimeSec,
        size: _juice.burnFlameSizeM * (0.6 + 0.6 * _unit()),
        seed: _unit(),
      );
    }
  }

  double _unit() => _random.nextDouble();
  double _signed(double half) => (2 * _unit() - 1) * half;
}
