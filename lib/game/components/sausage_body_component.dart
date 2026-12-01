import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame_forge2d/flame_forge2d.dart';

import '../../config/game_config.dart';
import '../game_assets.dart';
import 'debug_paint.dart';

/// The sausage: a dynamic capsule rolling along the X axis only (§2.1).
///
/// The body size comes from the config and the sprite is stretched to it,
/// never the other way round (D-014). Mass is fixed at 1 kg, so `tiltForce`
/// is the acceleration at full tilt regardless of the body size.
final class SausageBodyComponent extends BodyComponent {
  SausageBodyComponent({
    required PhysicsConfig physics,
    required this._linearDamping,
  }) : _halfWidth = physics.sausageHalfWidthNorm * physics.grillWidthM,
       _tiltForce = physics.tiltForce,
       _restitution = physics.wallRestitution,
       super(renderBody: false, paint: debugBodyPaint());

  final double _halfWidth;
  final double _tiltForce;
  final double _restitution;
  final double _linearDamping;
  final Vector2 _force = Vector2.zero();

  /// The body keeps the proportions of the visible sausage in the art.
  double get _halfHeight => _halfWidth * ArtMetrics.sausageHeightToWidth;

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
    await add(
      SpriteComponent(
        sprite: Sprite(game.images.fromCache(GameAssets.sausageRaw)),
        // Transparent margins stick out of the body; the opaque part fits it.
        size: Vector2(
          2 * _halfWidth / ArtMetrics.sausageOpaqueWidth,
          2 * _halfHeight / ArtMetrics.sausageOpaqueHeight,
        ),
        anchor: Anchor.center,
      ),
    );
  }

  /// Horizontal force for this frame; call before the world step.
  void applyTilt(double tilt) {
    body.applyForce(_force..setValues(tilt * _tiltForce, 0));
    _lockToXAxis();
  }

  void _lockToXAxis() {
    final velocity = body.linearVelocity;
    if (velocity.y != 0) body.linearVelocity = velocity..y = 0;
  }
}
