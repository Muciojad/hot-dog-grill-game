import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../config/game_config.dart';
import '../../core/simulation/run_session.dart';
import '../coal_bed_uniforms.dart';
import '../game_assets.dart';
import '../view_mapping.dart';

/// Coal bed under the grate drawn by `shaders/coal_bed.frag`: the coals
/// glow along their cracks where the heat field is hot, and the Flare-Up
/// zone heats up while telegraphed (§2.2). Only reads the session.
final class CoalBedComponent extends PositionComponent with HasGameReference {
  CoalBedComponent({
    required this._session,
    required HeatConfig heat,
    required GrateLayout grate,
  }) : _uniforms = CoalBedUniforms(
         look: CoalGlowLook.fromHeatConfig(heat),
         openingWidth: ArtMetrics.grateInnerWidth,
         sourceCellCount: heat.cellCount,
       ),
       super(
         position: Vector2(0, grate.centerY),
         size: Vector2(grate.width, grate.height),
         anchor: Anchor.center,
       );

  static const String shaderAsset = 'shaders/coal_bed.frag';

  final RunSession _session;
  final CoalBedUniforms _uniforms;
  final Paint _paint = Paint();
  late final Rect _rect = size.toRect();
  FragmentShader? _shader;

  // A shader that fails to compile on some backend leaves the coal bed
  // empty instead of failing the whole game load.
  @override
  Future<void> onLoad() async {
    final FragmentProgram program;
    try {
      program = await FragmentProgram.fromAsset(shaderAsset);
    } on Exception catch (error) {
      debugPrint('Coal shader unavailable: $error');
      return;
    }
    final shader = program.fragmentShader()
      ..setImageSampler(0, game.images.fromCache(GameAssets.coals));
    _paint.shader = shader;
    _shader = shader;
    _refreshUniforms(shader, CoalBedUniforms.length);
  }

  @override
  void update(double dt) {
    final shader = _shader;
    if (shader == null) return;
    _refreshUniforms(shader, CoalBedUniforms.staticIndex, dt: dt);
  }

  /// Writes the first [count] uniforms; the rest never change after load.
  void _refreshUniforms(FragmentShader shader, int count, {double dt = 0}) {
    _uniforms.update(
      width: size.x,
      height: size.y,
      dt: dt,
      cells: _session.heatCells,
      flare: _session.flarePhase,
    );
    final values = _uniforms.values;
    for (var i = 0; i < count; i++) {
      shader.setFloat(i, values[i]);
    }
  }

  @override
  void render(Canvas canvas) {
    if (_shader == null) return;
    canvas.drawRect(_rect, _paint);
  }

  @override
  void onRemove() {
    _paint.shader = null;
    _shader?.dispose();
    _shader = null;
    super.onRemove();
  }
}
