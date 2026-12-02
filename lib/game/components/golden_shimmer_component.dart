import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/effects.dart';

import '../game_assets.dart';

/// Additive golden pulse over the sausage while it sits in the golden
/// window (§2.3). Same silhouette as the sausage sprites, centred.
final class GoldenShimmerComponent extends SpriteComponent
    with HasGameReference {
  GoldenShimmerComponent({
    required Vector2 spriteSize,
    required this._periodSec,
    required this._peakOpacity,
  }) : super(size: spriteSize, anchor: Anchor.center);

  static const Color _gold = Color(0xFFFFC83A);

  /// Fading out is quick, so a pack or a burn does not leave a glow behind.
  static const double _fadeOutSec = 0.12;

  final double _periodSec;
  final double _peakOpacity;
  bool _on = false;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    sprite = Sprite(game.images.fromCache(GameAssets.sausageCooked));
    paint
      ..blendMode = BlendMode.plus
      ..colorFilter = const ColorFilter.mode(_gold, BlendMode.modulate);
    opacity = 0;
  }

  /// Idempotent; call only once loaded.
  void turn({required bool on}) {
    if (on == _on) return;
    _on = on;
    removeAll(children.whereType<Effect>().toList());
    if (on) {
      add(
        OpacityEffect.to(
          _peakOpacity,
          EffectController(
            duration: _periodSec / 2,
            alternate: true,
            infinite: true,
          ),
        ),
      );
    } else {
      add(OpacityEffect.to(0, EffectController(duration: _fadeOutSec)));
    }
  }

  /// Hides at once (the sausage left the grill).
  void reset() {
    _on = false;
    removeAll(children.whereType<Effect>().toList());
    opacity = 0;
  }
}
