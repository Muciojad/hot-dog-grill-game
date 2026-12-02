import 'dart:ui';

import 'package:flame/components.dart';

import '../field_layout.dart';
import '../game_assets.dart';
import '../hotdog_forge_game.dart';

/// [_coalBed] under the grate, placed by [GrateLayout] and clipped to the
/// field frame's opening so neither shows through the frame's corners.
final class GrillBackgroundComponent extends Component
    with HasGameReference<HotdogForgeGame> {
  GrillBackgroundComponent({
    required this._grate,
    required FieldLayout field,
    required this._coalBed,
  }) : _clip = RRect.fromLTRBR(
         field.openingLeft - field.clipBleed,
         field.openingTop - field.clipBleed,
         field.openingRight + field.clipBleed,
         field.openingBottom + field.clipBleed,
         Radius.circular(field.clipCornerRadius),
       ),
       super(priority: -1);

  final GrateLayout _grate;
  final Component _coalBed;
  final RRect _clip;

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

  @override
  void renderTree(Canvas canvas) {
    canvas
      ..save()
      ..clipRRect(_clip);
    super.renderTree(canvas);
    canvas.restore();
  }
}
