import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/animation.dart' show Curves;

import '../../config/game_config.dart';
import '../game_assets.dart';
import '../juice/sausage_lean.dart';
import '../view_mapping.dart';
import 'debug_paint.dart';
import 'golden_shimmer_component.dart';
import 'sausage_sprites_component.dart';

/// The sausage: a dynamic capsule rolling along the X axis only (§2.1).
///
/// The body size comes from the config and the sprite is stretched to it,
/// never the other way round (D-014). Mass is fixed at 1 kg, so `tiltForce`
/// is the acceleration at full tilt regardless of the body size.
final class SausageBodyComponent extends BodyComponent {
  SausageBodyComponent({
    required PhysicsConfig physics,
    required JuiceConfig juice,
    required this._linearDamping,
  }) : _halfWidth = physics.sausageHalfWidthM,
       _halfGrill = physics.grillWidthM / 2,
       _tiltForce = physics.tiltForce,
       _restitution = physics.wallRestitution,
       _lean = SausageLean(
         radPerMps: juice.leanRadPerMps,
         maxRad: juice.maxLeanRad,
       ),
       _shimmerPeriodSec = juice.goldenShimmerPeriodSec,
       _shimmerOpacity = juice.goldenShimmerOpacity,
       super(renderBody: false, paint: debugBodyPaint());

  final double _halfWidth;
  final double _halfGrill;
  final double _tiltForce;
  final double _restitution;
  final double _linearDamping;
  final SausageLean _lean;
  final double _shimmerPeriodSec;
  final double _shimmerOpacity;
  final Vector2 _force = Vector2.zero();
  late final SausageSpritesComponent _sprites;
  late final GoldenShimmerComponent _shimmer;

  /// Body centre in the simulation's `x ∈ [-1, 1]` (grill edge = ±1).
  double get normX => body.position.x / _halfGrill;

  /// Sprite size: the transparent margins stick out of the body, the opaque
  /// part fits it.
  Vector2 get spriteSize => Vector2(
    2 * _halfWidth / ArtMetrics.sausageOpaqueWidth,
    2 * _halfHeight / ArtMetrics.sausageOpaqueHeight,
  );

  /// The body keeps the proportions of the visible sausage in the art.
  double get _halfHeight => ArtMetrics.sausageLength(_halfWidth) / 2;

  /// Vertical capsule: radius = half-width, caps inside the half-height.
  double get _capOffset => _halfHeight - _halfWidth;

  double get _area =>
      math.pi * _halfWidth * _halfWidth + 4 * _halfWidth * _capOffset;

  @override
  Body createBody() {
    final body = world.createBody(
      BodyDef(
        type: BodyType.dynamic,
        linearDamping: _linearDamping,
        gravityScale: 0,
        fixedRotation: true,
        enableSleep: false,
      ),
    );
    body.createShape(
      Capsule(
        center1: Vector2(0, -_capOffset),
        center2: Vector2(0, _capOffset),
        radius: _halfWidth,
      ),
      ShapeDef(
        density: 1 / _area,
        material: SurfaceMaterial(friction: 0, restitution: _restitution),
      ),
    );
    return body;
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _sprites = SausageSpritesComponent(spriteSize: spriteSize);
    _shimmer = GoldenShimmerComponent(
      spriteSize: spriteSize,
      periodSec: _shimmerPeriodSec,
      peakOpacity: _shimmerOpacity,
    );
    await add(_sprites);
    await _sprites.add(_shimmer);
  }

  /// The sprites lean with the rolling velocity; the body never rotates.
  @override
  void update(double dt) {
    super.update(dt);
    if (isOnGrill) _sprites.angle = _lean.angleFor(body.linearVelocity.x);
  }

  /// False between [pack] and [respawn].
  bool get isOnGrill => _sprites.isVisible;

  /// Call only once loaded.
  void showLayers(SausageLayers layers) => _sprites.showLayers(layers);

  /// Golden-window pulse; call only once loaded.
  void shimmer({required bool on}) => _shimmer.turn(on: on);

  /// Per-round rolling resistance; call only once loaded.
  void setDamping(double linearDamping) => body.linearDamping = linearDamping;

  /// Horizontal force for this frame; call before the world step.
  void applyTilt(double tilt) {
    body.applyForce(_force..setValues(tilt * _tiltForce, 0));
    _lockToXAxis();
  }

  /// Packed: a flight copy takes over the look, so the body leaves the
  /// simulation and hides until [respawn].
  void pack() {
    body
      ..linearVelocity = Vector2.zero()
      ..isEnabled = false;
    _shimmer.reset();
    _sprites
      ..isVisible = false
      ..angle = 0;
  }

  /// Puts a fresh sausage at rest at [normX] and lets it land over [landSec].
  void respawn(
    double normX, {
    required double landSec,
    double fromScale = 0.6,
  }) {
    body
      ..isEnabled = true
      ..setTransform(Vector2(normX * _halfGrill, 0), const Rot.identity())
      ..linearVelocity = Vector2.zero();
    _shimmer.reset();
    _sprites
      ..isVisible = true
      ..angle = 0
      ..removeAll(_sprites.children.whereType<Effect>().toList())
      ..scale.setAll(fromScale)
      ..add(
        ScaleEffect.to(
          Vector2.all(1),
          EffectController(duration: landSec, curve: Curves.easeOutBack),
        ),
      );
  }

  void _lockToXAxis() {
    final velocity = body.linearVelocity;
    if (velocity.y != 0) body.linearVelocity = velocity..y = 0;
  }
}
