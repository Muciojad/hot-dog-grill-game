import 'package:flame/components.dart';
import 'package:flame_forge2d/flame_forge2d.dart';

/// The Forge2D world with a time scale for hitstop: physics, particles and
/// effects slow down together, while the camera (shake) keeps real time.
final class GrillWorld extends Forge2DWorld with HasTimeScale {
  GrillWorld({super.gravity});
}
