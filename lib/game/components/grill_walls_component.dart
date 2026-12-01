import 'package:flame_forge2d/flame_forge2d.dart';

import '../../config/game_config.dart';
import 'debug_paint.dart';

/// Invisible grill walls at `x = ±grillWidthM / 2` with a slight bounce (§2.1).
final class GrillWallsComponent extends BodyComponent {
  GrillWallsComponent(PhysicsConfig physics)
    : super(
        renderBody: false,
        paint: debugBodyPaint(),
        bodyDef: BodyDef(),
        shapeSpecs: [
          for (final side in const [-1.0, 1.0])
            _wall(side * physics.grillWidthM / 2, physics),
        ],
      );

  static ShapeSpec _wall(double x, PhysicsConfig physics) {
    // Walls span the grill's height and more, so the sausage never slips past
    // an end even on very tall screens.
    final halfLength = physics.grillWidthM;
    return ShapeSpec(
      Segment(
        point1: Vector2(x, -halfLength),
        point2: Vector2(x, halfLength),
      ),
      ShapeDef(
        material: SurfaceMaterial(
          friction: 0,
          restitution: physics.wallRestitution,
        ),
      ),
    );
  }
}
