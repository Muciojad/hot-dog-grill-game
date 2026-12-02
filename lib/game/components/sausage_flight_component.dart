import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/animation.dart' show Curves;

import '../view_mapping.dart';
import 'sausage_sprites_component.dart';

/// A packed sausage flying from the grill into the streak counter, shrinking
/// on the way. Independent of the body, so the next sausage can spawn
/// meanwhile; removes itself on arrival.
final class SausageFlightComponent extends PositionComponent {
  SausageFlightComponent({
    required Vector2 from,
    required this._to,
    required this._spriteSize,
    required this._layers,
    required this._durationSec,
    required this._endScale,
    required this._squashAmount,
    required this._squashSec,
    required this._onArrived,
  }) : super(position: from.clone(), priority: 1);

  final Vector2 _to;
  final Vector2 _spriteSize;
  final SausageLayers _layers;
  final double _durationSec;
  final double _endScale;
  final double _squashAmount;
  final double _squashSec;
  final void Function() _onArrived;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    // Each effect advances its own controller.
    EffectController flight() =>
        EffectController(duration: _durationSec, curve: Curves.easeInCubic);
    // Squash & stretch on the sprites, so it does not fight the shrink.
    final sprites = SausageSpritesComponent(
      spriteSize: _spriteSize,
      layers: _layers,
    );
    await addAll([
      sprites,
      ScaleEffect.to(Vector2.all(_endScale), flight()),
      MoveEffect.to(_to, flight(), onComplete: _arrive),
    ]);
    if (_squashAmount > 0) {
      await sprites.add(
        ScaleEffect.to(
          Vector2(1 + _squashAmount, 1 - _squashAmount),
          EffectController(duration: _squashSec, alternate: true),
        ),
      );
    }
  }

  void _arrive() {
    _onArrived();
    removeFromParent();
  }
}
