import 'package:flame/components.dart';

import '../game_assets.dart';
import '../hotdog_forge_game.dart';

/// [_coalBed] under the grate, both covering the whole visible world as
/// placed by [GrateLayout].
final class GrillBackgroundComponent extends Component
    with HasGameReference<HotdogForgeGame> {
  GrillBackgroundComponent({required this._grate, required this._coalBed})
    : super(priority: -1);

  final GrateLayout _grate;
  final Component _coalBed;

  @override
  Future<void> onLoad() async {
    final grate = SpriteComponent(
      sprite: Sprite(game.images.fromCache(GameAssets.grillGrate)),
      size: Vector2(_grate.width, _grate.height),
      position: Vector2(0, _grate.centerY),
      anchor: Anchor.center,
    );
    await addAll([_coalBed, grate]);
  }
}
