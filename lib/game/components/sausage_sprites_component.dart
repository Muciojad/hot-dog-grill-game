import 'package:flame/components.dart';

import '../game_assets.dart';
import '../view_mapping.dart';

/// Raw sausage sprite with the cooked and burnt ones cross-faded over it
/// (same silhouette in all three images). Centred on its position.
final class SausageSpritesComponent extends PositionComponent
    with HasGameReference, HasVisibility {
  /// [spriteSize] includes the PNGs' transparent margins.
  SausageSpritesComponent({required this._spriteSize, SausageLayers? layers})
    : _initial = layers ?? (cooked: 0, burnt: 0);

  final Vector2 _spriteSize;
  final SausageLayers _initial;
  late final SpriteComponent _cooked;
  late final SpriteComponent _burnt;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _cooked = _layer(GameAssets.sausageCooked);
    _burnt = _layer(GameAssets.sausageBurnt);
    await addAll([_layer(GameAssets.sausageRaw), _cooked, _burnt]);
    showLayers(_initial);
  }

  SpriteComponent _layer(String image) => SpriteComponent(
    sprite: Sprite(game.images.fromCache(image)),
    size: _spriteSize,
    anchor: Anchor.center,
  );

  /// Call only once loaded.
  void showLayers(SausageLayers layers) {
    _cooked.opacity = layers.cooked;
    _burnt.opacity = layers.burnt;
  }
}
