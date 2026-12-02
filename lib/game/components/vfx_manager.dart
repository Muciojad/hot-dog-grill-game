import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/particles.dart';
import 'package:flame_forge2d/flame_forge2d.dart';

import '../../config/game_config.dart';
import '../../core/simulation/heat_field.dart';
import '../game_assets.dart';
import '../juice/emission_accumulator.dart';
import '../juice/hitstop_clock.dart';
import '../juice/particle_budget.dart';
import '../juice/trail_rates.dart';
import '../juice/vfx_cue.dart';
import 'budgeted_particles.dart';
import 'camera_shaker.dart';
import 'sausage_body_component.dart';
import 'spark_particles.dart';
import 'vfx_particles.dart';

/// Plays [VfxCue]s and the state-driven trails (steam, warning smoke) in the
/// world, within the particle budget from `JuiceConfig` (D-006, D-019).
final class VfxManager extends Component with HasGameReference<Forge2DGame> {
  VfxManager({
    required this._juice,
    required HeatConfig heat,
    required this._sausage,
    required double halfGrillM,
    required this._random,
  }) : hitstop = HitstopClock(slowScale: _juice.hitstopTimeScale),
       _budget = ParticleBudget(
         maxParticles: _juice.maxParticles,
         maxEmitters: _juice.maxEmitters,
       ),
       _rates = TrailRates(
         steamPerSecAtBaseHeat: _juice.steamPerSecAtBaseHeat,
         baseHeat: heat.baseHeat,
         smokePerSecWhenBurnt: _juice.smokePerSecWhenBurnt,
       ),
       _halfGrillM = halfGrillM,
       _zoneHalfWidthM = heat.flareUpZoneHalfWidthNorm * halfGrillM;

  /// Field particles: above the sausage, below the field frame (1).
  static const int _fieldPriority = 0;

  /// The pack burst flashes over the streak counter (2).
  static const int _counterPriority = 3;

  /// Advanced by the game with real frame time (it slows the world down).
  final HitstopClock hitstop;
  final JuiceConfig _juice;
  final SausageBodyComponent _sausage;
  final math.Random _random;
  final ParticleBudget _budget;
  final TrailRates _rates;
  final double _halfGrillM;
  final double _zoneHalfWidthM;
  final EmissionAccumulator _steam = EmissionAccumulator();
  final EmissionAccumulator _smoke = EmissionAccumulator();
  final EmissionAccumulator _flames = EmissionAccumulator();
  final List<EmissionAccumulator> _greaseFlames = [];
  late final CameraShaker _shaker = CameraShaker(_juice);
  late final VfxParticles _particles;
  late final SparkParticles _sparks = SparkParticles(
    juice: _juice,
    random: _random,
  );
  late final Sprite _star;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    final images = game.images;
    _particles = VfxParticles(
      juice: _juice,
      puff: images.fromCache(GameAssets.smokePuff),
      random: _random,
    );
    _star = Sprite(images.fromCache(GameAssets.burstStar));
  }

  void play(Iterable<VfxCue> cues) {
    for (final cue in cues) {
      switch (cue) {
        case CameraShake():
          _shaker.shake(game.camera.viewfinder);
        case FlareSparks(:final normX):
          _flareBurst(Vector2(normX * _halfGrillM, _sausage.body.position.y));
        case GreaseFlare(:final normX):
          _greaseBurst(Vector2(normX * _halfGrillM, _sausage.body.position.y));
        case Hitstop():
          hitstop.trigger(_juice.hitstopSec);
        case GoldenShimmer(:final on):
          _sausage.shimmer(on: on);
        case SmokeBurst():
          _puffsAtSausage(
            _juice.burntSmokeCount,
            VfxLook.smoke,
            _juice.smokeLifetimeSec,
            VfxLook.smokeRiseMps,
          );
        case SteamPuff():
          _puffsAtSausage(
            _juice.undercookedPuffCount,
            VfxLook.steam,
            _juice.steamLifetimeSec,
            VfxLook.steamRiseMps,
          );
      }
    }
  }

  /// Per-frame trails from the heat under the sausage, its burnt layer and
  /// whether it [burning] after a burnt failure; [dt] is the (hitstop-
  /// scaled) simulation step.
  void emitTrails({
    required double dt,
    required double heat,
    required double burnt,
    required bool burning,
  }) {
    final flames = _flames.take(burning ? _juice.burnFlamesPerSec : 0, dt);
    if (flames > 0 && _sausage.isOnGrill) {
      _emit(
        flames,
        _sausage.body.position,
        (count) => _particles.flames(
          count: count,
          halfHeight: _sausageHalfLength * VfxLook.flameSpreadShare,
        ),
      );
    }
    _puffsAtSausage(
      _steam.take(_rates.steamFor(heat), dt),
      VfxLook.steam,
      _juice.steamLifetimeSec,
      VfxLook.steamRiseMps,
      trail: true,
    );
    _puffsAtSausage(
      _smoke.take(_rates.smokeFor(burnt), dt),
      VfxLook.smoke,
      _juice.smokeLifetimeSec,
      VfxLook.smokeRiseMps,
      trail: true,
    );
  }

  /// Per-frame flames over burning grease cells; [fire] is the grease fire
  /// `[0, 1]` per heat cell, left to right.
  void emitGreaseFlames({required double dt, required List<double> fire}) {
    while (_greaseFlames.length < fire.length) {
      _greaseFlames.add(EmissionAccumulator());
    }
    for (var i = 0; i < fire.length; i++) {
      final count = _greaseFlames[i].take(
        _juice.greaseFlamesPerSec * fire[i],
        dt,
      );
      if (count == 0) continue;
      final normX = HeatField.cellCenterXOf(i, fire.length);
      _emit(
        count,
        Vector2(normX * _halfGrillM, _sausage.body.position.y),
        (count) => _particles.flames(
          count: count,
          halfHeight: _sausageHalfLength * VfxLook.flameSpreadShare,
        ),
      );
    }
  }

  /// The packed sausage reached the streak counter at [at].
  void packLanded(Vector2 at) {
    _emit(
      _juice.packBurstCount,
      at,
      (count) => _sparks.burst(
        count: count,
        halfWidth: 0,
        halfHeight: 0,
        topSpeedMps: _juice.packBurstSpeedMps,
        sideways: false,
        palette: SparkParticles.gold,
      ),
      priority: _counterPriority,
    );
    _burstStar(at);
  }

  double get _sausageHalfLength => _sausage.spriteSize.y / 4;

  /// Flash first, so the streaks draw over it.
  void _flareBurst(Vector2 at) {
    if (_juice.flareFlashSizeM > 0) {
      _emit(1, at, (_) => _sparks.flash(_juice.flareFlashSizeM));
    }
    _emit(
      _juice.flareSparkCount,
      at,
      (count) => _sparks.burst(
        count: count,
        halfWidth: _zoneHalfWidthM * VfxLook.sparkZoneShare,
        halfHeight: _sausageHalfLength,
        topSpeedMps: _juice.sparkSpeedMps,
        sideways: true,
      ),
    );
  }

  /// A sausage-wide cousin of [_flareBurst].
  void _greaseBurst(Vector2 at) {
    if (_juice.greaseFlashSizeM > 0) {
      _emit(1, at, (_) => _sparks.flash(_juice.greaseFlashSizeM));
    }
    _emit(
      _juice.greaseSparkCount,
      at,
      (count) => _sparks.burst(
        count: count,
        halfWidth: _sausageHalfLength,
        halfHeight: _sausageHalfLength,
        topSpeedMps: _juice.sparkSpeedMps,
        sideways: true,
      ),
    );
  }

  /// [trail] puffs only use their share of the budget.
  void _puffsAtSausage(
    int count,
    Color color,
    double life,
    double rise, {
    bool trail = false,
  }) {
    if (count <= 0 || !_sausage.isOnGrill) return;
    _emit(
      count,
      _sausage.body.position,
      (granted) => _particles.puffs(
        count: granted,
        color: color,
        lifetimeSec: life,
        riseMps: rise,
        halfHeight: _sausageHalfLength,
      ),
      share: trail ? _juice.trailBudgetShare : 1,
    );
  }

  void _emit(
    int requested,
    Vector2 at,
    Particle Function(int count) build, {
    int priority = _fieldPriority,
    double share = 1,
  }) {
    final granted = _budget.reserve(requested, share: share);
    if (granted == 0) return;
    game.world.add(
      BudgetedParticles(
        budget: _budget,
        granted: granted,
        particle: build(granted),
        position: at.clone(),
        priority: priority,
      ),
    );
  }

  void _burstStar(Vector2 at) {
    EffectController life() =>
        EffectController(duration: _juice.burstStarDurationSec);
    game.world.add(
      SpriteComponent(
        sprite: _star,
        position: at.clone(),
        size: Vector2.all(_juice.burstStarSizeM),
        anchor: Anchor.center,
        scale: Vector2.all(VfxLook.starStartScale),
        priority: _counterPriority,
        paint: Paint()
          ..blendMode = BlendMode.plus
          ..colorFilter = ColorFilter.mode(
            SparkParticles.gold.hot,
            BlendMode.modulate,
          ),
        children: [
          ScaleEffect.to(Vector2.all(1), life()),
          RotateEffect.by(2 * math.pi * _juice.burstStarSpinTurns, life()),
          OpacityEffect.fadeOut(life()),
          RemoveEffect(delay: _juice.burstStarDurationSec),
        ],
      ),
    );
  }
}
