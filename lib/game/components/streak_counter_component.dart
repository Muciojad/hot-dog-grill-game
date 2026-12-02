import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/painting.dart';

import '../../ui/art/ui_art.dart';
import '../../ui/text/ui_typography.dart';
import '../game_assets.dart';
import '../streak_counter_layout.dart';
import 'nine_slice_component.dart';

/// Hot-dog icon with the packed-sausage count in the top-right corner.
/// Shows what the game tells it — the count is the run's streak.
final class StreakCounterComponent extends PositionComponent
    with HasGameReference {
  StreakCounterComponent(
    this._layout, {
    this.popScale = 1.35,
    this.popSec = 0.09,
  }) : super(
         position: Vector2(_layout.iconCenterX, _layout.iconCenterY),
         priority: 2,
       );

  /// Text is laid out at this pixel size and scaled down to world metres;
  /// sub-1 font sizes render poorly.
  static const double _fontPx = 64;

  final StreakCounterLayout _layout;
  final double popScale;
  final double popSec;
  final PositionComponent _icon = PositionComponent();
  late final PositionComponent _labelPivot;
  late final TextComponent _label;

  /// World point the packed sausage flies to.
  Vector2 get target => position;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    final images = game.images;
    await _icon.addAll([
      SpriteComponent(
        sprite: Sprite(images.fromCache(GameAssets.bun)),
        size: Vector2(_layout.bunSpriteWidth, _layout.bunSpriteHeight),
        anchor: Anchor.center,
      ),
      SpriteComponent(
        sprite: Sprite(images.fromCache(GameAssets.sausageCooked)),
        size: Vector2(_layout.sausageSpriteWidth, _layout.sausageSpriteHeight),
        anchor: Anchor.center,
      ),
    ]);
    _label = TextComponent(
      text: '0',
      anchor: Anchor.centerRight,
      scale: Vector2.all(_layout.labelHeight / _fontPx),
      textRenderer: TextPaint(style: _labelStyle),
    );
    _labelPivot = PositionComponent(
      position: Vector2(_layout.labelRight - _layout.iconCenterX, 0),
      children: [_label],
    );
    await addAll([_background(), _icon, _labelPivot]);
  }

  NineSliceComponent _background() {
    final layout = _layout;
    return NineSliceComponent(
      slice: UiArt.bar,
      borderScale: layout.barHeight / UiArt.bar.height,
      position: Vector2(layout.barLeft - layout.iconCenterX, 0),
      size: Vector2(layout.barRight - layout.barLeft, layout.barHeight),
      anchor: Anchor.centerLeft,
      priority: -1,
    );
  }

  static const TextStyle _labelStyle = TextStyle(
    fontFamily: UiTypography.family,
    fontSize: _fontPx,
    fontWeight: FontWeight.w900,
    color: Color(0xFFFFFFFF),
    shadows: [Shadow(color: Color(0xCC000000), blurRadius: 6)],
  );

  /// Shows [count] without animation (new run). Call only once loaded.
  void show(int count) {
    _label.text = '$count';
    for (final part in [_icon, _labelPivot]) {
      _settle(part);
    }
  }

  /// A sausage landed: shows [count] with a scale pop of the count and icon.
  void pop(int count) {
    _label.text = '$count';
    for (final part in [_icon, _labelPivot]) {
      _settle(part);
      part.add(
        ScaleEffect.to(
          Vector2.all(popScale),
          EffectController(duration: popSec, reverseDuration: popSec),
        ),
      );
    }
  }

  /// Back to rest, so rapid pops do not compound.
  static void _settle(PositionComponent part) {
    part
      ..removeAll(part.children.whereType<Effect>().toList())
      ..scale.setAll(1);
  }
}
