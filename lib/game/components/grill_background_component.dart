import 'dart:math' as math;

import 'package:flame/components.dart';

import '../game_assets.dart';
import '../hotdog_forge_game.dart';

/// Coal bed covering the whole visible world, then [_coalGlow], with the
/// grate on top whose inner opening spans exactly the walls (`±grillWidth / 2`).
final class GrillBackgroundComponent extends Component
    with HasGameReference<HotdogForgeGame> {
  GrillBackgroundComponent({required this._grillWidth, required this._coalGlow})
    : super(priority: -1);

  final double _grillWidth;
  final Component _coalGlow;
  late final SpriteComponent _coals;
  double _coalsSide = 0;

  @override
  Future<void> onLoad() async {
    _coals = SpriteComponent(
      sprite: Sprite(game.images.fromCache(GameAssets.grillCoals)),
      anchor: Anchor.center,
    );
    final grate = SpriteComponent(
      sprite: Sprite(game.images.fromCache(GameAssets.grillGrate)),
      size: Vector2.all(ArtMetrics.grateSideFor(_grillWidth)),
      anchor: Anchor.center,
    );
    await addAll([_coals, _coalGlow, grate]);
  }

  // The camera zoom settles after resize events, so the visible rect is
  // checked every frame; resizing happens only when it actually changed.
  @override
  void update(double dt) {
    final visible = game.camera.visibleWorldRect;
    final side = math.max(visible.width, visible.height);
    if (side == _coalsSide) return;
    _coalsSide = side;
    _coals
      ..size.setAll(side)
      ..position.setValues(visible.center.dx, visible.center.dy);
  }
}
